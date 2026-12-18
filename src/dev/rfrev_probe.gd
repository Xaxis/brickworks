## rfrev: what comes back after a window really dies around a Save (restorefix,
## gaterev G2). Each case is two runs of the app in its own process, one data
## folder: run A opens a model, edits, lets its autosave land, and acts (Save,
## Save as, another program's write, a record from before) until the process
## kills itself (OS.kill, SIGKILL: nothing more written, nothing flushed); run B
## is a new process that restores as a start does, then presses Save once.
## This driver judges what B brought back and what its Save wrote against
## three rules: the newest of the autosave and the last Save comes back (or the
## person is asked), a file holding newer work is never written over unasked,
## and nothing is asked where nothing changed (no false "saved in another
## window").
##
##   godot --headless --path . --script src/dev/rfrev_probe.gd
##   RFREV_CASES=kill_after_note,legacy_unsaved (default: all)
## Runs unchanged on pre261 (it names nothing only restorefix has).
extends SceneTree

const MODELS := "user://models/"
const SESSION := "user://sessions/probe/"
const ORTHANC := "res://models/orthanc.ldr"
const MARK := 22
const WATCHDOG := 3000.0
## case: [model, newest marks expected back, file changed since the work knew
## it (an ask is right), what B's Save leaves in the file (marks; -1: as it was)]
const CASES := {
	"kill_before_save": ["small", 1, false, 1],
	"kill_in_save_before_note": ["small", 1, true, -1],
	"kill_after_note": ["small", 2, false, 2],
	"kill_during_write": ["small", 1, true, -1],
	"kill_after_next_autosave": ["small", 3, false, 3],
	"kill_edit_after_save": ["small", 2, false, 2],
	"saveas_new": ["small", 2, false, 2],
	"save_over_other": ["small", 2, false, 2],
	"outside_change": ["small", 1, true, -1],
	"outside_after_save": ["small", 1, true, -1],
	"deleted": ["small", 1, false, 1],
	"same_bytes": ["small", 1, false, 1],
	"legacy_unsaved": ["small", 1, false, 1],
	"legacy_none": ["small", 1, false, 1],
	"big_after_note": ["big", 2, false, 2],
	"big_before_note": ["big", 1, true, -1],
	# restorefix2: the record and the autosave stored apart (R1), as the web's
	# copy to IndexedDB leaves them: the newer record beside the older autosave,
	# and the Save's note beside the autosave after it. restorefix3: the newer
	# record carries the Save's note ("last_saved", "last_after"), so beside the
	# very autosave that Save came after, the save comes back unasked.
	"record_newer": ["small", 2, false, 2],
	"record_older_note": ["small", 3, true, -1],
	# restorefix3: the record of the autosave after a Save beside a still newer
	# autosave (a kill between that autosave's move and its record's write).
	# The carried note does not bring the older save back over it: asked.
	"record_behind": ["small", 3, true, -1],
	# rfrev2 L1: a title whose file name the old rule did not make again the
	# same (three spaces in a row, a space at the 60th character). Killed just
	# after its Save, as kill_after_note.
	"long_name": ["small", 2, false, 2],
	# rfrev2: the other store orders of the web's copy. The Save's file never
	# stored while the autosave after it and its record were (one copy listed
	# the autosave and the record just before the Save and stored them after
	# the next autosave; the copy that listed the file died with the tab): the
	# file holds this tab's own last save but one, older than all the work.
	"save_not_stored": ["small", 3, false, 3],
	# The Save's note stored with the autosave before it, its file not.
	"note_file_not_stored": ["small", 1, false, 1],
	# The first start after the update: a record from before (no "autosave",
	# no "known") beside the autosave before a Save (G2 at the update).
	"legacy_after_save": ["small", 1, true, -1],
	# Another program changed the file after the autosave; the start asks and
	# the person answers Keep yours, then closes with no edit. The next start
	# has nothing new to ask: they chose, and nothing changed since.
	"keep_then_restart": ["small", 1, false, 1],
	# rfrev3: another window (Versions, or Keep mine and Save of an older copy,
	# or a program) puts back the bytes this window's first Save replaced,
	# after the work's autosave landed: a change made elsewhere, newer than
	# the work. The start asks; the first Save does not write over it.
	"revert_elsewhere": ["small", 3, true, -1],
	# rfrev3: Save, its autosave lands, then the edit before the Save is undone:
	# the undone model's autosave is byte for byte the one that Save came after.
	# Killed between that autosave's move and its record's write: the newest
	# work is the undone model, beside the record of the autosave after the
	# Save. Asked, as record_behind, with the undone model back.
	"undo_before_save": ["small", 1, true, -1],
	# rfrev3: a title with two spaces in a row (rfrev2 L1's commoner sibling),
	# saved, an edit's autosave lands, killed. Nothing changed elsewhere.
	"spaced_title": ["small", 2, false, 2],
	# restorefix4: F1 with the work going on. Another window puts back the
	# bytes this window's Save replaced, and this window edits on: its next
	# autosave lands after that write, so the autosave's time cannot tell the
	# revert from this window's own older Save. The time the Save left the
	# file can.
	"revert_then_edit": ["small", 3, true, -1],
	# restorefix4: F2's sibling in the Save's note. Save, then the edit before
	# it undone; the undone model's autosave lands, its record lost: the note
	# beside an autosave byte for byte the one it came after, written after
	# the Save. Asked, with the undone model back.
	"undo_after_note": ["small", 1, true, -1],
	# restorefix4: rfrev3 L1a. A model the old rule saved as "<59 letters> .ldr"
	# (a title over 60 with a space at the 60th), with a version kept then:
	# opened from File › Open, edited, saved, edited, killed. Its Saves write
	# that file, Versions keeps one history, and the restart binds it.
	"old_long_name": ["small", 3, false, 3],
	# restorefix4: rfrev3 L2. Another program changes the file, the offer
	# shows, the person saves under another name, then presses Keep mine if
	# the offer is still there. Killed; the restart binds the new name's file.
	"keep_after_saveas": ["small", 2, false, 2],
	# restorefix5: a record in a form with no times beside the autosave of newer
	# work, its file byte for byte the record's "known" and last written after
	# that autosave (gaterev beside_same, by a real kill). {title, file, known}:
	# the form before a record named its autosave. Bound by the bytes: the file
	# this window last saw, nothing asked, whatever the times say.
	"known_no_times": ["small", 1, false, 1],
	# restorefix5: the form before the times (the autosave named, "wrote" and
	# "last_saved" carried, no "last_at"), after a Save and an edit's autosave,
	# the file byte for byte "known" and last written after the autosave.
	"known_rf3_form": ["small", 2, false, 2],
}
## old_long_name's title: 59 letters, then a space at the 60th.
const OLD_LONG := "abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefg tail"
## spaced_title's title, as typed into the name field.
const SPACED := "Rf  Spaced"
const KEEP_CASE := "keep_then_restart"
## long_name's title: after the old rule's one replace it kept two spaces, and
## the 60th character of the name made from it is a space.
const LONG_TITLE := "Rf   Long aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa tail"
## Names whose file name is checked made again the same, and kept where the
## old rule's already was.
const NAMES := ["Rf Model", "Rf   Model", "A    B", "  lead and trail  ", "My  Castle",
	"Wizard's Tower", "x/y:z*?", LONG_TITLE,
	"abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefg tail",
	"abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefgh tail"]
const BYTES_FILES := ["res://models/car.ldr", "res://models/house.ldr", "res://models/castle.ldr",
	"res://models/boat.ldr", "res://models/rocket.ldr", "res://models/lighthouse.ldr",
	"/mnt/Projects/brickworks/bench/results/kt4review-2026-11-07/fixtures/leocad.ldr",
	"/mnt/Projects/brickworks/bench/results/kt4review-2026-11-07/fixtures/lpub.ldr",
	"/mnt/Projects/brickworks/bench/results/kt4review-2026-11-07/fixtures/mlcad.ldr",
	"/mnt/Projects/brickworks/bench/results/kt4review-2026-11-07/fixtures/studio.ldr"]

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _socket: Variant
var _rpc_id: int = 0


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


func _arg(name: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(name + "="):
			return argument.substr(name.length() + 1)
	return ""


func _run() -> void:
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("rfrev probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	var phase: String = _arg("--rfphase")
	if phase.is_empty():
		await _drive()
		return
	# What run A left, read before this run's start can touch anything.
	var left: Dictionary = _left_on_disk() if phase in ["b", "bkeep"] else {}
	await _up()
	if phase == "a":
		await _phase_a(_arg("--rfcase"))
		_note({"killed": "never"})
		quit(3)
	elif phase == "b":
		await _phase_b(_arg("--rfcase"), left)
		quit(0)
	elif phase == "bkeep":
		await _phase_bkeep(left)
		quit(0)
	elif phase == "bytes":
		await _phase_bytes()
		quit(1 if _failures > 0 else 0)


# -- the driver: one process per run, the data folder shared ----------------------


func _drive() -> void:
	var listed: Array = Array(OS.get_environment("RFREV_CASES").split(",", false))
	if listed.is_empty():
		listed = CASES.keys()
	listed.append("bytes")
	print("TREE %s" % ["restorefix" if ModelStore.new().has_method("md5_of") else "pre261"])
	_names()
	for name: String in listed:
		print("\n== %s" % name)
		var started: int = Time.get_ticks_msec()
		var before: int = _failures
		if name == "bytes":
			var said: Array = _child("bytes", "")
			_check("bytes: the run passed (exit %d)" % int(said[0]), int(said[0]) == 0)
		elif CASES.has(name):
			_wipe()
			var a: Array = _child("a", name)
			var noted: Dictionary = _read_json("user://rf_a.json")
			print("  A exit %d, noted %s" % [int(a[0]), JSON.stringify(noted).left(300)])
			if name == KEEP_CASE:
				# A start that asks, answered Keep yours, the app closed with no
				# edit; then the next start, judged as B.
				var kept: Array = _child("bkeep", name)
				print("  B1 (Keep yours, closed) exit %d" % int(kept[0]))
			var b: Array = _child("b", name)
			var got: Dictionary = {}
			for line: String in str(b[1]).split("\n"):
				if line.begins_with("RFRESULT "):
					got = JSON.parse_string(line.substr(9))
			_judge(name, noted, got)
		else:
			_check("no such case %s" % name, false)
		print("CASE %s: %s (%.1f s)" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before), (Time.get_ticks_msec() - started) / 1000.0])
	print("\nrfrev probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	quit(1 if _failures > 0 else 0)


## rfrev2 L1: a model's file name, made from its title, is made again the same
## (every restore check asks that of it), and a title whose name the old rule
## already made so keeps that name. Prints each name both ways: those that
## differ are the saved files whose names change.
func _names() -> void:
	print("\n== names")
	for name: String in NAMES:
		var once: String = ModelStore._safe_name(name)
		var old: String = _old_safe_name(name)
		print("  name \"%s\" -> \"%s\" (the old rule: \"%s\"%s)" % [name, once, old,
			", its own" if _old_safe_name(old) == old else ", not its own"])
		_check("names: \"%s\" is made again the same" % once, ModelStore._safe_name(once) == once)
		# A name with marks (keepA's NAME_MARKS: "Wizard's Tower") is a file of
		# its own name now; one saved under the old rule's is still found by it
		# (saved_path, name_marks_probe), so it is the old rule without the
		# marks that must stand.
		if _old_safe_name(old) == old:
			_check("names: \"%s\" keeps the name the old rule gave it, but for its marks" % name,
				ModelStore._safe_name_unmarked(name) == old)


## ModelStore._safe_name as it was before restorefix3.
static func _old_safe_name(name: String) -> String:
	var out: String = ""
	for character: String in name.strip_edges():
		if character.is_valid_identifier() or character in " -_":
			out += character
		elif character.to_lower() != character.to_upper() or character.is_valid_int():
			out += character
	out = out.strip_edges().replace("  ", " ")
	return out.substr(0, 60)


## Run this script again as [param phase] of [param name], in its own process.
## [exit, its RF lines].
func _child(phase: String, name: String) -> Array:
	var output: Array = []
	var arguments := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://src/dev/rfrev_probe.gd", "--", "--rfphase=" + phase, "--rfcase=" + name])
	var code: int = OS.execute(OS.get_executable_path(), arguments, output, true)
	var text: String = str(output[0]) if not output.is_empty() else ""
	var kept := PackedStringArray()
	for line: String in text.split("\n"):
		if line.begins_with("RF") or line.begins_with("  ok") or line.begins_with("  FAIL") \
				or line.contains("SCRIPT ERROR") or line.begins_with("   at:") or line.begins_with("  rf "):
			kept.append(line)
			print("    %s: %s" % [phase, line.left(400)])
	return [code, "\n".join(kept)]


func _wipe() -> void:
	for folder: String in [MODELS, SESSION]:
		DirAccess.make_dir_recursive_absolute(folder)
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute("user://rf_a.json")


## Where a journal beside the autosave says the file the work was made against
## and its bytes, written before the autosave lands and naming it by its bytes
## (docbind3, ModelStore.JOURNAL_FILE), a record left behind the newest
## autosave no longer leaves the start blind: the file still holds those bytes,
## the work is newer than all of it, and its first Save writes unasked. Asked
## before only because nothing beside the work could say so.
## The undone model's autosave is byte for byte the one the Save came after,
## but the journal's newest entry for those bytes is the undone model's, made
## against the Save's file, which still holds them: it comes back, and the
## first Save writes it.
const JOURNAL_KNOWS := {
	"record_older_note": ["small", 3, false, 3],
	"record_behind": ["small", 3, false, 3],
	"undo_before_save": ["small", 1, false, 1],
	"undo_after_note": ["small", 1, false, 1],
}


static func _journal_tree() -> bool:
	return (load("res://src/parts/model_store.gd") as Script).get_script_constant_map().has("JOURNAL_FILE")


func _judge(name: String, noted: Dictionary, got: Dictionary) -> void:
	var want: Array = JOURNAL_KNOWS[name] if JOURNAL_KNOWS.has(name) and _journal_tree() else CASES[name]
	if got.is_empty():
		_check("%s: B reported" % name, false)
		return
	if not _check("%s: A was killed where meant (%s)" % [name, str(noted.get("killed", "?"))],
			str(noted.get("killed", "never")) != "never"):
		return
	var back: int = int(got.get("marks", -1))
	var asked: bool = bool(got.get("offer", false)) or bool(got.get("asked_at_save", false))
	print("  B: back %d parts, %d marked, as \"%s\", its file %s (%s); offer %s; Save %s (%s); file after %d marked"
		% [int(got.get("back", -1)), back, str(got.get("title", "")), str(got.get("file", "")),
		str(got.get("bound", "")), got.get("offer", false), got.get("saved", false),
		str(got.get("refused", "")).left(120), int(got.get("file_marks_after", -9))])
	if name in ["undo_before_save", "undo_after_note"]:
		_check("%s: as set up, the undone model's autosave is byte for byte the one the Save came after"
			% name, bool(noted.get("undone_is_before_save", false)))
	if name == "old_long_name":
		var models: Array = got.get("models", [])
		_check("%s: one file for the model, the old rule's (%s)" % [name, ", ".join(models)],
			models.size() == 1 and str(models[0]) == str(noted.get("path", "")).get_file())
		_check("%s: Versions keeps one history: the version from before and both Saves (%d)"
			% [name, int(got.get("versions", -1))], int(got.get("versions", -1)) >= 3)
	if name in ["known_no_times", "known_rf3_form"]:
		_check("%s: as set up, the file is the record's \"known\", no times in the record, and the file last written after the autosave (%d > %d)"
			% [name, int(noted.get("file_at", 0)), int(noted.get("autosave_at", 0))],
			bool(noted.get("file_is_known", false)) and not bool(noted.get("record_has_times", true))
			and int(noted.get("file_at", 0)) > int(noted.get("autosave_at", 0)))
	if name == "keep_after_saveas":
		_check("%s: as set up, the offer showed before the Save as" % name, bool(noted.get("raised", false)))
		_check("%s: the offer is gone once the model is saved under another name" % name,
			not bool(noted.get("offer_after_save", true)))
	var newest: int = int(want[1])
	var changed: bool = bool(want[2])
	if changed:
		_check("%s: the file changed since the work knew it: the person is asked" % name, asked)
		_check("%s: and the file is left as it was by the first Save" % name,
			bool(got.get("file_kept", false)))
		_check("%s: what comes back is the newest work this window had (%d marked)" % [name, newest],
			back == newest)
		# restorefix2 R3: nobody is known to have saved it elsewhere.
		_check("%s: the ask names no other tab or window (\"%s\")" % [name, str(got.get("words", "")).left(160)],
			not str(got.get("words", "")).contains("another"))
	else:
		_check("%s: the newest (%d marked) comes back" % [name, newest], back == newest)
		_check("%s: nothing changed elsewhere: nothing asked (no offer, Save not refused)" % name,
			not asked)
		_check("%s: the first Save writes it (%d marked in the file)" % [name, int(want[3])],
			bool(got.get("saved", false)) and int(got.get("file_marks_after", -9)) == int(want[3]))


# -- the app in this process ------------------------------------------------------


func _up() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	_store = _main.get("_store")
	if _store != null:
		_store.keeps = false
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


static func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


static func _put(path: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


static func _read_json(path: String) -> Dictionary:
	var said: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) \
		if FileAccess.file_exists(path) else null
	return said if said is Dictionary else {}


## What run A did, kept on disk before it dies (its printing is lost with it).
static func _note(said: Dictionary) -> void:
	var was: Dictionary = _read_json("user://rf_a.json")
	was.merge(said, true)
	_put("user://rf_a.json", JSON.stringify(was).to_utf8_buffer())


func _die(where: String) -> void:
	_note({"killed": where, "own_file": _own_file(), "autosave_marks": _marked(_bytes(ModelStore.autosave()))})
	OS.kill(OS.get_process_id())


static func _own_file() -> String:
	var path: String = TabSession.path("autosave_file.json")
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "(none)"


static func _small(title: String) -> PackedByteArray:
	return "\n".join(PackedStringArray(["0 " + title, "0 Name: " + title + ".ldr",
		"0 Author: rfrev", "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP",
		"1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP", ""])).to_utf8_buffer()


## The colour of the first part line changed by one digit: another program's save.
static func _mutate(bytes: PackedByteArray) -> PackedByteArray:
	var lines: PackedStringArray = bytes.get_string_from_utf8().split("\n")
	for n: int in lines.size():
		var fields: PackedStringArray = lines[n].strip_edges().split(" ", false)
		if fields.size() >= 15 and fields[0] == "1":
			fields[1] = "4" if fields[1] != "4" else "1"
			lines[n] = " ".join(fields)
			break
	return "\n".join(lines).to_utf8_buffer()


static func _marked(bytes: PackedByteArray) -> int:
	var count: int = 0
	for line: String in bytes.get_string_from_utf8().split("\n"):
		var fields: PackedStringArray = line.strip_edges().split(" ", false)
		if fields.size() >= 15 and fields[0] == "1" and fields[1] == str(MARK):
			count += 1
	return count


func _world_marked() -> int:
	var count: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.color_code == MARK:
			count += 1
	return count


func _until(done: Callable, seconds: float) -> bool:
	var by: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not bool(done.call()):
		if Time.get_ticks_msec() > by:
			return false
		await process_frame
	return true


func _settled() -> void:
	await _until(func() -> bool: return not _store.laying and _store.awaited.is_empty(), 900.0)
	await _frames(8)


func _say(tool: String, arguments: Dictionary) -> String:
	_rpc_id += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _rpc_id,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text: String = ""
	if answer is Dictionary:
		for block: Dictionary in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
			text += str(block.get("text", ""))
	return text


## [param bytes] put at the file [param title] names and opened as open_model
## opens it. The file.
func _fresh(bytes: PackedByteArray, title: String) -> String:
	var path: String = ModelStore.saved_path(title)
	_put(path, bytes)
	_main.call("clear_model")
	await _frames(4)
	var said: String = await _say("open_model", {"name": path.get_file().get_basename()})
	await _settled()
	print("  rf opened %s: %s" % [path.get_file(), said.get_slice("\n", 0).left(120)])
	return path


func _paint(which: int) -> void:
	var bricks: Array = _world.bricks()
	bricks.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
	var brick: BrickWorld.Brick = bricks[which % bricks.size()]
	_builder.paint_brick(brick.id, MARK)
	_store.touch()


func _autosave_lands() -> bool:
	_store.keeps = true
	await _frames(2)
	var landed: bool = await _until(func() -> bool: return _store.written(), 900.0)
	await _frames(10)
	return landed and _store.written()


func _bar_save() -> bool:
	return await _bar._on_save()


func _offer() -> ReloadOffer:
	return _main.get("_reload_offer")


func _poll() -> void:
	_main.set("_tabs_looked", 0)
	_main.call("_watch_other_tabs")
	await _frames(2)


# -- run A: up to the kill --------------------------------------------------------


func _phase_a(name: String) -> void:
	var want: Array = CASES[name]
	var big: bool = str(want[0]) == "big"
	var title: String = LONG_TITLE if name == "long_name" else (OLD_LONG if name == "old_long_name"
		else "Rf Model")
	var base: PackedByteArray = FileAccess.get_file_as_bytes(ORTHANC) if big else _small(title)
	if big:
		title = ModelStore.title_in(base.get_string_from_utf8(), "orthanc")
	var path: String = ""
	if name == "old_long_name":
		path = await _fresh_old(base, title)
	else:
		path = await _fresh(base, title)
	_note({"path": path, "title": _store.title, "parts": _world.brick_count()})
	_paint(0)
	if not await _autosave_lands():
		_note({"killed": "never", "why": "the first autosave never landed"})
		return
	_note({"after_first_autosave": _own_file()})
	match name:
		"kill_before_save":
			_paint(1)
			await _frames(2)
			_die("an edit after the autosave, no Save")
		"kill_in_save_before_note", "big_before_note":
			_paint(1)
			_store.kept_save.connect(func(_p: String) -> void: _die("the file written, before the note"),
				CONNECT_ONE_SHOT)
			await _bar_save()
		"kill_after_note", "big_after_note", "long_name":
			_paint(1)
			_store.saved.connect(func(_n: String) -> void: _die("Save done (its saved signal)"),
				CONNECT_ONE_SHOT)
			await _bar_save()
		"kill_during_write":
			_paint(1)
			var text: PackedByteArray = _store.saved_text().to_utf8_buffer()
			_put(path, text.slice(0, text.size() / 2))
			_die("half the Save's bytes written")
		"kill_after_next_autosave":
			_paint(1)
			await _bar_save()
			_paint(2)
			if await _autosave_lands():
				_die("the autosave after the Save landed")
		"kill_edit_after_save":
			_paint(1)
			await _bar_save()
			_store.keeps = false
			_paint(2)
			await _frames(2)
			_die("an edit after the Save, its autosave not landed")
		"saveas_new":
			_paint(1)
			_store.saved.connect(func(_n: String) -> void: _die("Save as Rf Second done"), CONNECT_ONE_SHOT)
			_store.save_as("Rf Second")
		"save_over_other":
			_put(ModelStore.saved_path("Rf Other"), _small("Rf Other"))
			_paint(1)
			_store.saved.connect(func(_n: String) -> void: _die("Saved over Rf Other"), CONNECT_ONE_SHOT)
			_store.save_as("Rf Other", true)
		"outside_change", "outside_after_save", "keep_then_restart":
			if name == "outside_after_save":
				_paint(1)
				await _bar_save()
				_note({"after_save": _own_file()})
			var theirs: PackedByteArray = _mutate(_bytes(path))
			_put(path, theirs)
			_touch_on(path, 2)
			_note({"theirs_md5": _md5(theirs)})
			_die("another program wrote the file")
		"deleted":
			DirAccess.remove_absolute(path)
			_die("the file deleted")
		"same_bytes":
			_store.keeps = false
			_put(path, _bytes(path))
			_touch_on(path, 2)
			_die("the file written again, the same bytes")
		"legacy_unsaved":
			_store.keeps = false
			_put(TabSession.path("autosave_file.json"),
				JSON.stringify({"title": _store.title, "file": path.get_file()}).to_utf8_buffer())
			_die("a record from before restorefix (no known)")
		"legacy_none":
			_store.keeps = false
			DirAccess.remove_absolute(TabSession.path("autosave_file.json"))
			_die("no record at all (before 11-24)")
		"record_newer":
			# The autosave after a Save lands with its record; the storage
			# keeps that record but still the autosave before the Save.
			_paint(1)
			var older: PackedByteArray = _bytes(ModelStore.autosave())
			# Kept with it, as the browser's storage keeps a file's time
			# with its bytes and gives both back (restorefix4).
			var older_at: int = FileAccess.get_modified_time(ModelStore.autosave())
			await _bar_save()
			if not await _autosave_lands() or _own_file().contains("\"saved\""):
				_note({"why": "the autosave after the Save never landed: %s" % _own_file()})
				return
			_store.keeps = false
			_note({"newer_record": _own_file()})
			_put(ModelStore.autosave(), older)
			_touch_at(ModelStore.autosave(), older_at)
			_die("the record of the autosave after the Save, beside the autosave before it")
		"record_older_note":
			# The Save's note stored, and the autosave after the next edit,
			# but not the record that went with that autosave.
			_paint(1)
			await _bar_save()
			var noted: PackedByteArray = _bytes(TabSession.path("autosave_file.json"))
			if not noted.get_string_from_utf8().contains("\"saved\""):
				_note({"why": "the Save left no note: %s" % noted.get_string_from_utf8()})
				return
			_paint(2)
			if not await _autosave_lands():
				_note({"why": "the autosave after the next edit never landed"})
				return
			_store.keeps = false
			_put(TabSession.path("autosave_file.json"), noted)
			_die("the Save's note beside the autosave of the edit after it")
		"record_behind":
			# Edit, Save, the autosave after the Save lands with its record;
			# edit, the next autosave lands, and its record is lost (killed
			# between the autosave's move and the record's write).
			_paint(1)
			await _bar_save()
			if not await _autosave_lands() or _own_file().contains("\"saved\""):
				_note({"why": "the autosave after the Save never landed: %s" % _own_file()})
				return
			var behind: PackedByteArray = _bytes(TabSession.path("autosave_file.json"))
			_paint(2)
			if not await _autosave_lands():
				_note({"why": "the autosave after the next edit never landed"})
				return
			_store.keeps = false
			_note({"record_put_back": behind.get_string_from_utf8()})
			_put(TabSession.path("autosave_file.json"), behind)
			_die("the newest autosave beside the record of the one before it")
		"save_not_stored":
			_paint(1)
			var before: PackedByteArray = _bytes(path)
			var before_at: int = FileAccess.get_modified_time(path)
			await _bar_save()
			_paint(2)
			if not await _autosave_lands() or _own_file().contains("\"saved\""):
				_note({"why": "the autosave after the Save never landed: %s" % _own_file()})
				return
			_store.keeps = false
			_note({"record": _own_file(), "file_before_save_marks": _marked(before)})
			_put(path, before)
			_touch_at(path, before_at)
			_die("the autosave after the Save and its record stored, the Save's file not")
		"note_file_not_stored":
			_paint(1)
			var before: PackedByteArray = _bytes(path)
			var before_at: int = FileAccess.get_modified_time(path)
			_store.saved.connect(func(_n: String) -> void:
				_store.keeps = false
				_put(path, before)
				_touch_at(path, before_at)
				_die("the Save's note stored, its file not"), CONNECT_ONE_SHOT)
			await _bar_save()
		"legacy_after_save":
			_paint(1)
			await _bar_save()
			_store.keeps = false
			_put(TabSession.path("autosave_file.json"),
				JSON.stringify({"title": _store.title, "file": path.get_file()}).to_utf8_buffer())
			_die("a record from before restorefix beside the autosave before a Save")
		"revert_elsewhere":
			var replaced: PackedByteArray = _bytes(path)
			_paint(1)
			await _bar_save()
			_paint(2)
			if not await _autosave_lands() or _own_file().contains("\"saved\""):
				_note({"why": "the autosave after the Save never landed: %s" % _own_file()})
				return
			_store.keeps = false
			_put(path, replaced)
			_touch_on(path, 2)
			_note({"record": _own_file(), "put_back_marks": _marked(replaced),
				"put_back_md5": _md5(replaced)})
			_die("another window put back the bytes this window's first Save replaced")
		"undo_before_save":
			var before_save: PackedByteArray = _bytes(ModelStore.autosave())
			_paint(1)
			await _bar_save()
			if not await _autosave_lands() or _own_file().contains("\"saved\""):
				_note({"why": "the autosave after the Save never landed: %s" % _own_file()})
				return
			var behind: PackedByteArray = _bytes(TabSession.path("autosave_file.json"))
			var undid: bool = _builder.undo()
			_store.touch()
			if not await _autosave_lands():
				_note({"why": "the undone model's autosave never landed"})
				return
			var undone: PackedByteArray = _bytes(ModelStore.autosave())
			_note({"undid": undid, "undone_is_before_save": undone == before_save,
				"undone_marks": _marked(undone), "before_save_md5": _md5(before_save),
				"undone_md5": _md5(undone), "record_put_back": behind.get_string_from_utf8()})
			_store.keeps = false
			_put(TabSession.path("autosave_file.json"), behind)
			_die("the undone model's autosave beside the record of the autosave after the Save")
		"spaced_title":
			var saved: bool = _store.save_as(SPACED)
			_paint(1)
			if not saved or not await _autosave_lands():
				_note({"why": "Save as \"%s\" (%s) or its autosave never landed" % [SPACED, saved]})
				return
			_store.keeps = false
			_note({"path": ModelStore.saved_path(SPACED), "record": _own_file()})
			_die("an edit's autosave after a Save under a title with two spaces in a row")
		"revert_then_edit":
			var replaced: PackedByteArray = _bytes(path)
			_paint(1)
			await _bar_save()
			_put(path, replaced)
			_touch_on(path, 1)
			_paint(2)
			if not await _autosave_lands() or _own_file().contains("\"saved\""):
				_note({"why": "the autosave after the put back never landed: %s" % _own_file()})
				return
			_store.keeps = false
			_note({"record": _own_file(), "put_back_md5": _md5(replaced),
				"file_at": FileAccess.get_modified_time(path),
				"autosave_at": FileAccess.get_modified_time(ModelStore.autosave())})
			_die("another window put back the bytes this window's Save replaced, then this one's autosave landed")
		"undo_after_note":
			var before_save: PackedByteArray = _bytes(ModelStore.autosave())
			_paint(1)
			await _bar_save()
			var noted: PackedByteArray = _bytes(TabSession.path("autosave_file.json"))
			if not noted.get_string_from_utf8().contains("\"saved\""):
				_note({"why": "the Save left no note: %s" % noted.get_string_from_utf8()})
				return
			var undid: bool = _builder.undo()
			_store.touch()
			if not await _autosave_lands():
				_note({"why": "the undone model's autosave never landed"})
				return
			var undone: PackedByteArray = _bytes(ModelStore.autosave())
			_note({"undid": undid, "undone_is_before_save": undone == before_save,
				"undone_marks": _marked(undone), "note_put_back": noted.get_string_from_utf8()})
			_store.keeps = false
			_put(TabSession.path("autosave_file.json"), noted)
			_die("the undone model's autosave beside the Save's note")
		"old_long_name":
			_paint(1)
			var saved: bool = await _bar_save()
			_paint(2)
			if not saved or not await _autosave_lands():
				_note({"why": "the Save (%s) or the autosave after it never landed" % saved})
				return
			_store.keeps = false
			_note({"saved_to": _newest_model(), "record": _own_file()})
			_die("an edit's autosave after a Save of a model the old rule named")
		"keep_after_saveas":
			var theirs: PackedByteArray = _mutate(_bytes(path))
			_put(path, theirs)
			_touch_on(path, 2)
			await _poll()
			var raised: bool = _offer() != null and _offer().showing()
			_paint(1)
			var saved: bool = _store.save_as("Rf Other")
			var still: bool = _offer() != null and _offer().showing()
			if still:
				_offer().keep()
			_note({"raised": raised, "saved_as": saved, "offer_after_save": still,
				"theirs_md5": _md5(theirs)})
			if not saved or not await _autosave_lands():
				_note({"why": "Save as Rf Other (%s) or its autosave never landed" % saved})
				return
			_store.keeps = false
			_note({"record": _own_file()})
			_die("Save as Rf Other while the offer showed, then Keep mine if it still showed")
		"known_no_times":
			_store.keeps = false
			_put(TabSession.path("autosave_file.json"), JSON.stringify({"title": _store.title,
				"file": path.get_file(), "known": _md5(_bytes(path))}).to_utf8_buffer())
			_after_autosave(path)
			_die("a record with \"known\" and no times, its file those bytes, written after the autosave")
		"known_rf3_form":
			var saved: bool = await _bar_save()
			_paint(1)
			if not saved or not await _autosave_lands() or _own_file().contains("\"saved\""):
				_note({"why": "the Save (%s) or the autosave after it never landed: %s" % [saved, _own_file()]})
				return
			_store.keeps = false
			var record: Dictionary = _read_json(TabSession.path("autosave_file.json"))
			_note({"record_had_times": record.has("last_at")})
			record.erase("last_at")
			record.erase("saved_at")
			_put(TabSession.path("autosave_file.json"), JSON.stringify(record).to_utf8_buffer())
			_after_autosave(path)
			_die("the autosave after a Save beside its record with no times, the file written after it")


## [param path] given a last write two seconds after the autosave's, its bytes
## as they are (a copy that keeps no times, the same bytes put back), and both
## times noted with the record.
func _after_autosave(path: String) -> void:
	_touch_at(path, FileAccess.get_modified_time(ModelStore.autosave()) + 2)
	var record: Dictionary = _read_json(TabSession.path("autosave_file.json"))
	_note({"record": _own_file(), "file_at": FileAccess.get_modified_time(path),
		"autosave_at": FileAccess.get_modified_time(ModelStore.autosave()),
		"file_is_known": _md5(_bytes(path)) == str(record.get("known", "")),
		"record_has_times": record.has("last_at") or record.has("saved_at")})


## [param bytes] put where the rule before restorefix3 saved a model called
## [param title], a version kept of it as a Save kept one then, and opened as
## File › Open opens it. The file.
func _fresh_old(bytes: PackedByteArray, title: String) -> String:
	var path: String = MODELS + _old_safe_name(title) + ".ldr"
	for stem: String in [_old_safe_name(title), ModelStore._safe_name(title)]:
		var folder: String = ModelVersions.folder(stem)
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
	_put(path, bytes)
	ModelVersions.keep(path.get_file().get_basename(), bytes.get_string_from_utf8(), bytes)
	_main.call("clear_model")
	await _frames(4)
	var placed: int = await _bar.open_with_progress(path)
	if placed >= 0:
		_bar.opened.emit(placed)
	await _settled()
	_bar._name.text = _store.title
	print("  rf opened %s as \"%s\" (%d placed), bound %s" % [path.get_file(), _store.title, placed,
		str(_store.get("_known_path")).get_file()])
	return path


## The saved model written last, by name.
static func _newest_model() -> String:
	var newest: String = ""
	var at: int = -1
	for file: String in DirAccess.get_files_at(MODELS):
		var when: int = FileAccess.get_modified_time(MODELS + file)
		if when > at:
			newest = file
			at = when
	return newest


func _touch_on(path: String, seconds: int) -> void:
	_touch_at(path, FileAccess.get_modified_time(path) + seconds)


## The file's last write put back to [param at] (s), as the browser's storage
## gives a file back the time it was stored with.
func _touch_at(path: String, at: int) -> void:
	OS.execute("touch", ["-m", "-d", "@%d" % at, ProjectSettings.globalize_path(path)], [])


static func _md5(bytes: PackedByteArray) -> String:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_MD5)
	if not bytes.is_empty():
		sum.update(bytes)
	return sum.finish().hex_encode()


# -- run B: the start's restore, then one Save ------------------------------------


func _phase_b(name: String, left: Dictionary) -> void:
	# What run A left, put back after this run's own start (a probe's start
	# opens the sample car), so the restore reads exactly that.
	_store.keeps = false
	_main.call("clear_model")
	await _frames(4)
	if _offer() != null:
		_offer().dismiss()
	_put_back(left)
	var noted: Dictionary = _read_json("user://rf_a.json")
	var path: String = str(noted.get("path", ""))
	if name == "saveas_new":
		path = ModelStore.saved_path("Rf Second")
	elif name in ["save_over_other", "keep_after_saveas"]:
		path = ModelStore.saved_path("Rf Other")
	var file_before: PackedByteArray = _bytes(path)
	_store.set("_own_file_said", "")
	_store.keeps = true
	var back: int = await _store.restore_fetched()
	await _settled()
	_bar._name.text = _store.title
	await _poll()
	var got: Dictionary = {"back": back, "title": _store.title, "marks": _world_marked(),
		"file": str(_store.get("_known_path")).get_file(), "bound": "unread" if int(_store.get("_known_time")) < 0
		else ("known" if _store.is_own_file(path) else "other"),
		"offer": _offer() != null and _offer().showing(), "record_at_start": str(left.get("own", ""))}
	print("RF B restored %d as \"%s\" (%d marked), bound %s to %s; offer %s" % [back, _store.title,
		got["marks"], got["bound"], got["file"], got["offer"]])
	var words: String = ""
	if _offer() != null and _offer().showing():
		words = _offer().words()
		_offer().dismiss()
	var ok: bool = await _bar_save()
	await _frames(6)
	await _poll()
	var after: PackedByteArray = _bytes(path)
	got["saved"] = ok
	got["refused"] = str(_store.refused)
	got["asked_at_save"] = not ok and (_offer() != null and _offer().showing())
	if _offer() != null and _offer().showing():
		words += " | " + _offer().words()
	got["words"] = (words + " | " + str(_store.refused)).strip_edges()
	got["file_marks_after"] = _marked(after)
	got["file_kept"] = after == file_before
	got["versions"] = _store.versions().size()
	var models: Array = []
	for file: String in DirAccess.get_files_at(MODELS):
		if file.ends_with(".ldr"):
			models.append(file)
	got["models"] = models
	print("RFRESULT " + JSON.stringify(got))


## A start as the app makes it (restore, then the store listens, as Main
## does), the ask answered Keep yours, a few seconds with no edit, and the
## app closed as a person closes it (no kill).
func _phase_bkeep(left: Dictionary) -> void:
	_store.keeps = false
	_main.call("clear_model")
	await _frames(4)
	if _offer() != null:
		_offer().dismiss()
	_put_back(left)
	_store.set("_own_file_said", "")
	# As at a start: nothing pending and nothing listened to until the restore
	# is down. This run's own start listened, and its clear above was heard as
	# an edit: the restore's model was then written again with its record at
	# whatever moment, before Keep yours or after, and the case judged that.
	_store.set("_pending", false)
	_store.set("_heard", [])
	_store.keeps = true
	var back: int = await _store.restore_fetched()
	await _settled()
	# Main listens once the restore is done: what the restore laid is not an
	# edit, and writes no autosave.
	_store.listen()
	_bar._name.text = _store.title
	await _poll()
	var asked: bool = _offer() != null and _offer().showing()
	if asked:
		_offer().keep()
	await _until(func() -> bool: return false, 5.0)
	print("RF B1 restored %d, bound %s, asked %s, Keep yours pressed; record now %s" % [back,
		"unread" if int(_store.get("_known_time")) < 0 else "known", asked, _own_file().left(300)])


func _left_on_disk() -> Dictionary:
	var files: Dictionary = {}
	for folder: String in [MODELS, SESSION]:
		for file: String in DirAccess.get_files_at(folder):
			files[folder + file] = _bytes(folder + file)
	var own: String = SESSION + "autosave_file.json"
	return {"files": files, "own": FileAccess.get_file_as_string(own) if FileAccess.file_exists(own) else "(none)",
		"times": _times(files.keys())}


func _times(paths: Array) -> Dictionary:
	var times: Dictionary = {}
	for path: String in paths:
		times[path] = FileAccess.get_modified_time(path)
	return times


## [param left] ([method _left_on_disk], read before this run's start touched
## anything): every file as it was, with its time, and nothing else.
func _put_back(left: Dictionary) -> void:
	var files: Dictionary = left["files"]
	for folder: String in [MODELS, SESSION]:
		for file: String in DirAccess.get_files_at(folder):
			if not files.has(folder + file):
				DirAccess.remove_absolute(folder + file)
	for path: String in files:
		if _bytes(path) != (files[path] as PackedByteArray):
			_put(path, files[path])
		var at: int = int((left["times"] as Dictionary)[path])
		OS.execute("touch", ["-m", "-d", "@%d" % at, ProjectSettings.globalize_path(path)], [])


# -- bytes: unedited opens of real files, Save, byte for byte ---------------------


func _phase_bytes() -> void:
	for source: String in BYTES_FILES:
		if not FileAccess.file_exists(source):
			_check("%s is here" % source, false)
			continue
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(source)
		var title: String = ModelStore.title_in(bytes.get_string_from_utf8(), source.get_file().get_basename())
		var path: String = ModelStore.saved_path(title)
		_put(path, bytes)
		var stamp: int = FileAccess.get_modified_time(path)
		_main.call("clear_model")
		await _frames(4)
		await _say("open_model", {"name": path.get_file().get_basename()})
		await _settled()
		var own: String = ModelStore.saved_path(_store.title)
		var ok: bool = await _bar_save()
		await _frames(4)
		_check("RF bytes %s: opened as \"%s\" (%d parts), saved unedited into %s, byte for byte" % [
			source.get_file(), _store.title, _world.brick_count(), own.get_file()],
			ok and own == path and _bytes(path) == bytes and FileAccess.get_modified_time(path) >= stamp)
	# What the store's hash of a file costs on this thread (an unedited Save of
	# Orthanc hashes its bytes here, not on a worker).
	var orthanc: PackedByteArray = FileAccess.get_file_as_bytes(ORTHANC)
	var began: int = Time.get_ticks_usec()
	for _n: int in 20:
		_md5(orthanc)
	print("RF md5 of Orthanc's %d bytes: %.2f ms each" % [orthanc.size(),
		(Time.get_ticks_usec() - began) / 20000.0])
