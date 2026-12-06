## docbind: documents, step 2 (docmodel.md, section 4): each document's file
## binding known by its bytes, and one gate where a person's file is written.
## The cases the reviews' probes (gaterev, saverev, twinrev, reoprev) have
## none for. Runs on the branch and on its base alike where it names nothing
## only the branch has (asked with `in` first), so each FAIL says whether the
## base does the same.
##
##   godot --headless --path . --script src/dev/docbind_probe.gd -- \
##     [--db-cases=disk,fold,doc,journal,offer]
##
##   disk     gaterev G3: the file on the computer Save writes again
##            (ModelBar.on_disk), changed by another program between two
##            Saves, is not written over; unchanged, it is.
##   fold     gaterev G5: two names that differ only in case are one file
##            where the folder lists one of them (a disk that folds case, as
##            macOS and Windows answer), and two files where it lists both;
##            on this disk, Save as "castle" of the model of Castle.ldr is not
##            refused as another model's file, and writes castle.ldr.
##   doc      gaterev G1 at the store: a file the document wrote apart from
##            its own is written again only while it holds that, and never by
##            the next document.
##   journal  the autosave's first line holds the binding (its file and
##            bytes); a restore whose record is beside another autosave, or
##            that has none, binds by it, known when the
##            file holds those bytes (its first Save writes unasked) and asked
##            when not; the line is never written into a person's file.
##   offer    the reload offer carries the document: Keep mine on an offer
##            raised for another document binds nothing.
##
## docbind2 (bindrev's FIX FIRST fixed at the root):
##   apartundo  a file a session wrote apart from the model's own, after a
##              Clear that one undo put back: written again only while it
##              holds what was written (bindrev F1's sibling: that table was
##              keyed by the document's id, which the Clear changed).
##   moment     what a refused design's room is compared by (Main._room_moment)
##              is the same twice for a bound model: its file is said by value.
##   rename     the model's own file renamed in Open's list: the file goes on
##              being its own under the new name; a name typed in the field
##              stays a Save as; untyped, the title follows.
##   versions   "Market Stall" of stall.ldr: Versions lists stall.ldr's saves,
##              and a version opened Saves into stall.ldr (bindrev N1).
##   replace    Save as with Replace over a file a session wrote apart, saved
##              elsewhere since: the person's Replace writes it (bindrev N3).
##
## docbind3 (the journal beside the autosave, never in it):
##   cross      by hand: an autosave one build wrote, restored by another.
##              DB_CROSS=write: open Cross.ldr, paint, Save, paint, the
##              autosave written; the autosave, its record, its journal (where
##              the build writes one) and the file kept in user://db_cross/.
##              DB_CROSS=check (the other build, the same PROBE_DATA): those put
##              back, a restore, then Save: the work back whole, bound to
##              Cross.ldr as the file it knew, the first Save writes unasked,
##              no journal line in it.
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 1800.0
const CASES := ["disk", "fold", "doc", "journal", "offer", "apartundo", "moment", "rename", "versions",
	"replace"]
## Run by hand only, two processes of two builds on one data folder (PROBE_DATA).
const BY_HAND := ["cross"]

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _branch: bool = false
## FileBinding where the tree has it, looked up by its path: the base has none.
var _fb: Variant = null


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


func _cases() -> Array:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--db-cases="):
			return Array(argument.trim_prefix("--db-cases=").split(",", false))
	return CASES.duplicate()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("docbind probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	_branch = "binding" in _store
	if _branch:
		_fb = load("res://src/parts/file_binding.gd")
	print("TREE %s" % ["docbind" if _branch else "base"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	for name: String in _cases():
		print("\n== %s" % name)
		var before: int = _failures
		if name in CASES or name in BY_HAND:
			await call("_case_" + name)
		else:
			_check("no such case %s" % name, false)
		print("CASE %s: %s" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before)])
	print("\ndocbind probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


static func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


static func _put(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


## A small model of [param title]: three 2x4 bricks in two steps.
static func _small(title: String) -> PackedByteArray:
	return "\n".join(PackedStringArray(["0 " + title, "0 Name: " + title + ".ldr", "0 Author: docbind",
		"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP",
		"1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP", ""])).to_utf8_buffer()


## [param bytes] with the colour of the first part line changed by one digit:
## the same size, another file (another program's save of one colour).
static func _mutate(bytes: PackedByteArray) -> PackedByteArray:
	var text: String = bytes.get_string_from_utf8()
	var at: int = text.find("\n1 4 ")
	if at < 0:
		at = text.find("\n1 ")
	var out: PackedByteArray = bytes.duplicate()
	var digit: int = text.substr(0, at + 3).to_utf8_buffer().size()
	out[digit] = 49 if out[digit] != 49 else 52
	return out


func _clear_models() -> void:
	for file: String in DirAccess.get_files_at(MODELS):
		DirAccess.remove_absolute(MODELS + file)


func _settled() -> void:
	for _n: int in 1800:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(8)


func _fresh(bytes: PackedByteArray, file: String) -> String:
	_main.call("clear_model")
	await _frames(4)
	var offer: ReloadOffer = _main.get("_reload_offer")
	if offer != null:
		offer.dismiss()
	_clear_models()
	var path: String = MODELS + file
	_put(path, bytes)
	var placed: int = await _bar.open_with_progress(path)
	if placed >= 0:
		_bar.opened.emit(placed)
	await _settled()
	return path


func _paint(which: int = 0) -> void:
	var bricks: Array = _world.bricks()
	var brick: BrickWorld.Brick = bricks[which % bricks.size()]
	_builder.paint_brick(brick.id, 2 if brick.color_code != 2 else 25)
	_store.touch()


func _save() -> bool:
	var answer: Array = []
	(func() -> void: answer.append(await _bar._on_save())).call()
	for _n: int in 3000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	return not answer.is_empty() and bool(answer[0])


# -- cases ---------------------------------------------------------------------------


## gaterev G3: the file on the computer each Save writes again.
func _case_disk() -> void:
	var path: String = await _fresh(_small("Disk"), "Disk.ldr")
	var folder: String = OS.get_user_data_dir().path_join("docbind_disk")
	DirAccess.make_dir_recursive_absolute(folder)
	var disk: String = folder.path_join("Disk.ldr")
	if FileAccess.file_exists(disk):
		DirAccess.remove_absolute(disk)
	# As File > Save as on the desktop leaves it (ModelBar.save_to_file): the
	# file chosen in the dialog, which asked about one there.
	_bar.on_disk = disk
	if "_disk_chosen" in _bar:
		_bar.set("_disk_chosen", true)
	_paint(0)
	var first: bool = await _save()
	var wrote: PackedByteArray = _bytes(disk)
	_check("the first Save writes the file chosen (%s, %d bytes)" % [first, wrote.size()],
		first and not wrote.is_empty())
	# Saved again, nothing else touched it: written.
	_paint(1)
	await _save()
	var again: PackedByteArray = _bytes(disk)
	_check("a Save with the file as this window wrote it: written again", again != wrote and not again.is_empty())
	# Another program (LDCad, an editor, a sync tool) changes it.
	var theirs: PackedByteArray = _mutate(again)
	_put(disk, theirs)
	_paint(2)
	var third: bool = await _save()
	var status: String = (_bar.get("_status") as Label).text
	print("  after another program's change, Save: %s; bar \"%s\"" % [third, status.left(160)])
	_check("G3: another program's change to the file on the computer is not written over in silence",
		_bytes(disk) == theirs)
	_check("the model is still saved in the person's models (%s)" % path.get_file(),
		FileAccess.file_exists(path))
	_bar.on_disk = ""


## gaterev G5: names that differ only in case.
func _case_fold() -> void:
	if not _branch:
		print("  the base has no FileBinding: the rule is the branch's only (G5 is no FAIL on this disk)")
		return
	# As macOS or Windows answer: both names found, the folder listing one.
	_check("one file where both names are found and the folder lists one (a disk that folds case)",
		_fb.folds(true, true, PackedStringArray(["Castle.ldr", "Other.ldr"]), "Castle.ldr",
			"castle.ldr"))
	_check("two files where the folder lists both", not _fb.folds(true, true,
		PackedStringArray(["Castle.ldr", "castle.ldr"]), "Castle.ldr", "castle.ldr"))
	_check("two files where one is not found (a disk that keeps case apart)", not _fb.folds(true,
		false, PackedStringArray(["Castle.ldr"]), "Castle.ldr", "castle.ldr"))
	# This disk keeps case apart: Save as "castle" makes castle.ldr beside it.
	var path: String = await _fresh(_small("Castle"), "Castle.ldr")
	_check("on this disk the two names are two files", not _fb.same_path(path, MODELS + "castle.ldr"))
	_check("the model's own file is its own, by the same name", _store.is_own_file(path))
	_paint(0)
	var saved: bool = _store.save_as("castle")
	print("  Save as “castle”: %s; refused \"%s\"" % [saved, _store.refused])
	_check("Save as “castle” is not refused as another model's file; castle.ldr written",
		saved and FileAccess.file_exists(MODELS + "castle.ldr") and _bytes(path) == _small("Castle"))


## gaterev G1, at the store: a file written apart from the model's own.
func _case_doc() -> void:
	if not _branch:
		print("  the base keeps no file by its document: gaterev's mcp case shows G1 there")
		return
	await _fresh(_small("First"), "First.ldr")
	var apart: String = MODELS + "First copy.ldr"
	_paint(0)
	_check("a file apart from the model's own, new: written", _store.save_file(apart, _store.title))
	var mine: PackedByteArray = _bytes(apart)
	_paint(1)
	_check("written again while it holds what this document wrote", _store.save_file(apart, _store.title)
		and _bytes(apart) != mine)
	var theirs: PackedByteArray = _mutate(_bytes(apart))
	_put(apart, theirs)
	_paint(2)
	var over: bool = _store.save_file(apart, _store.title)
	print("  after another window's save of it: %s; refused \"%s\"" % [over, _store.refused])
	_check("saved elsewhere since: not written over", not over and _bytes(apart) == theirs)
	_check("the model's own file is still First.ldr", _store.is_own_file(MODELS + "First.ldr"))
	# Another model opened: another document, which wrote nothing.
	_put(MODELS + "Second.ldr", _small("Second"))
	var placed: int = await _bar.open_with_progress(MODELS + "Second.ldr")
	_bar.opened.emit(placed)
	await _settled()
	_put(apart, mine)
	_paint(0)
	var second: bool = _store.save_file(apart, _store.title)
	print("  Second open, save_file First copy.ldr: %s; refused \"%s\"" % [second, _store.refused])
	_check("the next document writes none of the last one's files", not second and _bytes(apart) == mine)


## The newest journal entry in [param journal_file] that names the autosave
## whose bytes hash to [param sha], {} for none.
static func _journal_entry(journal_file: String, sha: String) -> Dictionary:
	var reading := JSON.new()
	if reading.parse(_bytes(journal_file).get_string_from_utf8()) != OK or not reading.data is Dictionary:
		return {}
	var found: Dictionary = {}
	for entry: Variant in (reading.data as Dictionary).get("journal", []):
		if entry is Dictionary and str((entry as Dictionary).get("autosave_sha", "")) == sha:
			found = entry
	return found


## The autosave's journal (docbind3: beside it, never in it), and a restore
## whose record is beside another autosave; an autosave an older build wrote
## with the journal line first (docbind, docbind2) read by that line, which
## never reaches the model, a copy set aside for Undo of an open, or a file.
func _case_journal() -> void:
	var own_file: String = TabSession.path(ModelStore.OWN_FILE)
	var constants: Dictionary = (_store.get_script() as Script).get_script_constant_map()
	var journal_file: String = TabSession.path(str(constants.get("JOURNAL_FILE", "autosave_journal.json")))
	var path: String = await _fresh(_small("Journal"), "Journal.ldr")
	_store.keeps = true
	_paint(0)
	_store.write_now()
	await _frames(10)
	_store.keeps = false
	var work: PackedByteArray = _bytes(ModelStore.autosave())
	var auto: String = work.get_string_from_utf8()
	print("  the autosave's first line: %s" % auto.get_slice("\n", 0).left(200))
	_check("the autosave holds the model alone: no journal line, its first line the model's",
		not auto.contains("!BRICKWORKS JOURNAL") and auto.begins_with("0 Journal"))
	var journal_bytes: PackedByteArray = _bytes(journal_file)
	if _branch:
		var entry: Dictionary = _journal_entry(journal_file, ModelStore.sha256_of(work))
		print("  its journal: %s" % JSON.stringify(entry).left(300))
		_check("the journal beside it names it by its SHA-256 and holds the binding: its file and the SHA-256 it was made against",
			str(entry.get("file", "")) == "Journal.ldr" and str(entry.get("known_sha", "")) == _fb.sha_of(_bytes(path)))
		_check("…and the document it is", not str(entry.get("doc", "")).is_empty()
			and str(entry.get("doc", "")) == str(_store.get("doc_id")))
	# As docbind and docbind2 wrote the autosave: the journal line first.
	var legacy_line: String = "0 !BRICKWORKS JOURNAL " + JSON.stringify({"title": "Journal",
		"file": "Journal.ldr", "bound_as": "Journal", "known_sha": ModelStore.sha256_of(_small("Journal"))}) + "\n"
	for variant: String in ["apart_same", "apart_changed", "foreign", "legacy_same", "legacy_changed"]:
		_main.call("clear_model")
		await _frames(4)
		_put(MODELS + "Journal.ldr", _small("Journal"))
		var legacy: bool = variant.begins_with("legacy")
		if legacy:
			var old: PackedByteArray = legacy_line.to_utf8_buffer()
			old.append_array(work)
			_put(ModelStore.autosave(), old)
			DirAccess.remove_absolute(journal_file)
		elif variant == "foreign":
			# A journal that names other bytes only: it says nothing of this work.
			_put(ModelStore.autosave(), work)
			_put(journal_file, JSON.stringify({"journal": [{"autosave_sha": "0".repeat(64), "title": "Journal",
				"file": "Journal.ldr", "known_sha": ModelStore.sha256_of(_small("Journal"))}]}).to_utf8_buffer())
		else:
			_put(ModelStore.autosave(), work)
			_put(journal_file, journal_bytes)
		# The record stored beside another autosave than this one (the web's
		# copy stored one without the other; a kill between their writes).
		_put(own_file, JSON.stringify({"title": "Journal", "file": "Journal.ldr",
			"known": ModelStore.md5_of(_small("Journal")), "autosave": "0".repeat(32)}).to_utf8_buffer())
		var theirs: PackedByteArray = _mutate(_small("Journal"))
		if variant.ends_with("changed"):
			_put(path, theirs)
		var held: PackedByteArray = _bytes(path)
		var back: int = _store.restore()
		await _settled()
		_bar._name.text = _store.title
		print("  %s: restored %d as “%s”, file %s, unread %s" % [variant, back, _store.title,
			str(_store.get("_known_path")).get_file(), _store.known_unread()])
		if legacy:
			# Set aside by an open, then the open undone: the copy read as the
			# autosave is ([method ModelStore.read_kept]).
			_store.keeps = true
			_put(MODELS + "Other.ldr", _small("Other"))
			# The copy is the autosave's (copied, not made again) while it holds the model.
			print("  %s: the autosave holds the model %s, an autosave pending %s" % [variant,
				_store.get("_autosave_is_model"), _store.get("_pending")])
			if _branch and (_store.get_script() as Script).get_script_constant_map().has("JOURNAL_FILE"):
				var kept: Variant = _store.call("read_kept", ModelStore.autosave())
				_check("%s: the autosave read as one: the model's bytes without the line, the line read as its journal"
					% variant, (kept.get("model") as PackedByteArray).get_string_from_utf8().begins_with("0 Journal")
					and str((kept.get("legacy") as Dictionary).get("file", "")) == "Journal.ldr")
			# As a start with nothing changed since leaves it (here something
			# marked the model changed after the restore): the autosave on disk,
			# the older build's with its line first, is the model, so the open
			# copies it ([method ModelStore._copy_kept]) rather than make it.
			_store.set("_autosave_is_model", true)
			_store.set("_pending", false)
			var placed: int = await _bar.open_with_progress(MODELS + "Other.ldr")
			if placed >= 0:
				_bar.opened.emit(placed)
			await _settled()
			var copies: Array = _store.opened_over
			var copy: String = _bytes(str(copies.back()["path"])).get_string_from_utf8() if not copies.is_empty() else ""
			_check("%s: the copy an open sets aside is the model, no journal line (%d bytes), the autosave it was copied from still the older build's"
				% [variant, copy.length()], not copy.is_empty() and not copy.contains("!BRICKWORKS JOURNAL")
				and copy.begins_with("0 Journal")
				and _bytes(ModelStore.autosave()).get_string_from_utf8().begins_with("0 !BRICKWORKS JOURNAL "))
			var undone: bool = await _bar.reopen()
			await _settled()
			_store.keeps = false
			_bar._name.text = _store.title
			print("  %s: open undone %s, “%s”, file %s, unread %s" % [variant, undone, _store.title,
				str(_store.get("_known_path")).get_file(), _store.known_unread()])
			_check("%s: the undo of the open put Journal back" % variant, undone and _store.title == "Journal")
		_paint(1)
		var saved: bool = await _save()
		var after: PackedByteArray = _bytes(path)
		print("  %s: first Save %s; refused \"%s\"" % [variant, saved, _store.refused.left(140)])
		if variant.ends_with("same"):
			_check("%s: record beside another autosave, the file as the work knew it: the first Save writes, unasked"
				% variant, saved and after != held)
			_check("%s: no journal line in the person's file, its first line the model's" % variant,
				not after.get_string_from_utf8().contains("JOURNAL") and after.get_string_from_utf8().begins_with("0 Journal"))
			_check("%s: …every part in it" % variant, after.get_string_from_utf8().count("3001.dat") == 3)
		else:
			_check("%s: the file changed since, or nothing names this work: the first Save asks, theirs kept"
				% variant, not saved and after == held)
		var offer: ReloadOffer = _main.get("_reload_offer")
		if offer != null:
			offer.dismiss()
	# A person's file as docbind2's bug left it, the line first: opened, the
	# line is no part of the model, and an edit's Save drops it.
	var damaged: PackedByteArray = legacy_line.to_utf8_buffer()
	damaged.append_array(_small("Journal"))
	path = await _fresh(damaged, "Journal.ldr")
	print("  a file with the line first opened: “%s”, %d parts" % [_store.title, _world.brick_count()])
	_paint(0)
	var resaved: bool = await _save()
	var now: String = _bytes(path).get_string_from_utf8()
	_check("a file with the line first: opened as its model, and the edit's Save writes no journal line",
		_store.title == "Journal" and resaved and now.begins_with("0 Journal") and not now.contains("JOURNAL")
		and now.count("3001.dat") == 3)
	for file: String in [own_file, journal_file]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## By hand (BY_HAND): an autosave one build wrote, restored by another
## (DB_CROSS=write in one, DB_CROSS=check in the other, one PROBE_DATA).
func _case_cross() -> void:
	const STASH := "user://db_cross/"
	var session: Array = [ModelStore.autosave(), TabSession.path(ModelStore.OWN_FILE),
		TabSession.path("autosave_journal.json")]
	var step: String = OS.get_environment("DB_CROSS")
	print("  DB_CROSS=%s, tree %s" % [step, "with the journal beside the autosave" if
		(_store.get_script() as Script).get_script_constant_map().has("JOURNAL_FILE") else "without it"])
	if step == "write":
		DirAccess.make_dir_recursive_absolute(STASH)
		for file: String in DirAccess.get_files_at(STASH):
			DirAccess.remove_absolute(STASH + file)
		for file: String in session:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)
		var path: String = await _fresh(_small("Cross"), "Cross.ldr")
		_paint(0)
		var saved: bool = await _save()
		_paint(1)
		_store.keeps = true
		_store.write_now()
		await _frames(10)
		_store.keeps = false
		var auto: String = _bytes(ModelStore.autosave()).get_string_from_utf8()
		_check("write: Save made Cross.ldr, then the autosave of the edit after it landed",
			saved and auto.contains("0 Cross") and auto.count(" 2 ") + auto.count(" 25 ") >= 2)
		for file: String in session + [path]:
			if FileAccess.file_exists(file):
				_put(STASH + file.get_file(), _bytes(file))
		print("  kept: %s" % ", ".join(DirAccess.get_files_at(STASH)))
		return
	if step != "check":
		_check("DB_CROSS is write or check", false)
		return
	if not _check("check: the other build's files are there", FileAccess.file_exists(STASH + "autosave.ldr")
			and FileAccess.file_exists(STASH + "Cross.ldr")):
		return
	_main.call("clear_model")
	await _frames(4)
	_clear_models()
	for file: String in session:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
		if FileAccess.file_exists(STASH + file.get_file()):
			_put(file, _bytes(STASH + file.get_file()))
	var path: String = MODELS + "Cross.ldr"
	_put(path, _bytes(STASH + "Cross.ldr"))
	var held: PackedByteArray = _bytes(path)
	var back: int = _store.restore()
	await _settled()
	_bar._name.text = _store.title
	var colours: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.color_code in [2, 25]:
			colours += 1
	print("  restored %d as “%s”, %d parts, %d painted, file %s, unread %s" % [back, _store.title,
		_world.brick_count(), colours, str(_store.get("_known_path")).get_file(), _store.known_unread()])
	_check("check: the work comes back whole, both paints in it", _store.title == "Cross"
		and _world.brick_count() == 3 and colours == 2)
	_check("check: bound to Cross.ldr as the file it knew", str(_store.get("_known_path")) == path
		and not _store.known_unread())
	_paint(2)
	var saved: bool = await _save()
	var after: String = _bytes(path).get_string_from_utf8()
	print("  Save %s; refused \"%s\"" % [saved, _store.refused.left(140)])
	_check("check: the first Save writes it unasked, every part, no journal line", saved
		and _bytes(path) != held and after.count("3001.dat") == 3 and not after.contains("JOURNAL"))


## The offer carries the document it was raised for.
func _case_offer() -> void:
	if not _branch:
		print("  the base's offer carries a file, not a document")
		return
	var path: String = await _fresh(_small("Carry"), "Carry.ldr")
	await _frames(30)
	var theirs: PackedByteArray = _mutate(_small("Carry"))
	_put(path, theirs)
	_main.set("_tabs_looked", 0)
	_main.call("_watch_other_tabs")
	await _frames(2)
	var offer: ReloadOffer = _main.get("_reload_offer")
	_check("the poll offers the reload", offer != null and offer.showing())
	_check("the offer carries the document and its file", str(offer.get("_doc")) == _store.doc_id
		and str(offer.get("_path")) == path and str(offer.get("_seen")) == _fb.sha_of(theirs))
	# Another document now, the same file (as a second document of it will be):
	# Keep mine is not this document's choice, and takes nothing in.
	var known: String = str((_store.get("binding") as Object).get("known_sha"))
	_store.call("_another_document")
	offer.keep()
	_check("Keep mine on an offer raised for another document keeps nothing over the file",
		str((_store.get("binding") as Object).get("known_sha")) == known and known != _fb.sha_of(theirs))
	offer.dismiss()


# -- docbind2 ------------------------------------------------------------------


func _name_as(name: String) -> void:
	(_bar.get("_name") as LineEdit).text = name
	(_bar.get("_name") as LineEdit).text_changed.emit(name)


## A file a session wrote apart from the model's own, then a Clear that one
## undo puts back: what the model knows of that file comes back with it.
func _case_apartundo() -> void:
	await _fresh(_small("First"), "First.ldr")
	var apart: String = MODELS + "First copy.ldr"
	_paint(0)
	_check("a file apart from the model's own, new: written", _store.save_file(apart, _store.title))
	var mine: PackedByteArray = _bytes(apart)
	_main.call("clear_model", true, "docbind2 clear")
	await _frames(4)
	var undone: bool = _builder.undo()
	await _settled()
	print("  cleared and undone (%s): “%s”, own %s" % [undone, _store.title, _store.own_file().get_file()])
	_check("the Clear undone: the model is First.ldr's again", undone and _store.is_own_file(MODELS + "First.ldr"))
	var theirs: PackedByteArray = _mutate(mine)
	_put(apart, theirs)
	_paint(1)
	var over: bool = _store.save_file(apart, _store.title)
	print("  saved elsewhere since, save_file: %s \"%s\"" % [over, _store.refused.left(120)])
	_check("after a Clear and its undo, another window's save of a file written apart is not written over",
		not over and _bytes(apart) == theirs)
	_put(apart, mine)
	_paint(2)
	var again: bool = _store.save_file(apart, _store.title)
	print("  holding what was written, save_file: %s \"%s\"" % [again, _store.refused.left(120)])
	_check("…and holding what was written there, written again", again and _bytes(apart) != mine)


## What a refused design's room is compared by: the same twice for a bound
## model, a look for saves made elsewhere between.
func _case_moment() -> void:
	await _fresh(_small("Castle"), "Castle.ldr")
	var before: Array = _main.call("_room_moment")
	_main.set("_tabs_looked", 0)
	_main.call("_watch_other_tabs")
	await _frames(2)
	var after: Array = _main.call("_room_moment")
	_check("a bound model's moment is the same twice (the file said by value)", before[4] == after[4])


## The model's own file renamed in Open's list, with and without a name typed.
func _case_rename() -> void:
	var castle: PackedByteArray = _small("Castle")
	await _fresh(castle, "Castle.ldr")
	_paint(0)
	_name_as("Barn")
	await _frames(2)
	var said: String = _store.rename_saved("Castle", "Fort")
	await _frames(2)
	var fort: PackedByteArray = _bytes(MODELS + "Fort.ldr")
	print("  typed “Barn”, Castle renamed Fort in Open (%s): title “%s”, own %s" % [said, _store.title,
		_store.own_file().get_file()])
	_check("renamed with a name typed: the model's own file is Fort.ldr", said.is_empty()
		and _store.is_own_file(MODELS + "Fort.ldr"))
	_check("…the name typed stays", _store.title == "Barn")
	var saved: bool = await _save()
	print("  Save named “Barn”: %s; files %s" % [saved, DirAccess.get_files_at(MODELS)])
	_check("…Save is a Save as: Barn.ldr made, Fort.ldr as renamed", saved
		and FileAccess.file_exists(MODELS + "Barn.ldr") and _bytes(MODELS + "Fort.ldr") == fort)
	await _fresh(castle, "Castle.ldr")
	_paint(0)
	said = _store.rename_saved("Castle", "Fort")
	await _frames(2)
	fort = _bytes(MODELS + "Fort.ldr")
	_check("renamed untyped: the model is “Fort”, its own file Fort.ldr (%s)" % said, said.is_empty()
		and _store.title == "Fort" and _store.is_own_file(MODELS + "Fort.ldr"))
	_paint(1)
	saved = await _save()
	print("  Save: %s; files %s" % [saved, DirAccess.get_files_at(MODELS)])
	_check("…Save writes Fort.ldr, and no Castle.ldr comes back", saved and _bytes(MODELS + "Fort.ldr") != fort
		and not FileAccess.file_exists(MODELS + "Castle.ldr"))


## "Market Stall" of stall.ldr: its versions, and a version opened.
func _case_versions() -> void:
	var stall: String = MODELS + "stall.ldr"
	var other: String = MODELS + "Market Stall.ldr"
	await _fresh(_small("Market Stall"), "stall.ldr")
	_check("opened stall.ldr as “Market Stall”", _store.title == "Market Stall" and _store.is_own_file(stall))
	_paint(0)
	var saved: bool = await _save()
	_paint(1)
	saved = saved and await _save()
	_check("Save writes stall.ldr, twice, and no Market Stall.ldr", saved and FileAccess.file_exists(stall)
		and not FileAccess.file_exists(other))
	var versions: Array[ModelVersions.Version] = _store.versions()
	var newest: String = ModelVersions.read(versions[0].path) if not versions.is_empty() else ""
	print("  versions: %d, the newest %d bytes; stall.ldr %d bytes" % [versions.size(), newest.length(),
		_bytes(stall).size()])
	_check("Versions lists stall.ldr's saves, the newest its last Save", versions.size() >= 2
		and newest == FileAccess.get_file_as_string(stall))
	if versions.size() < 2:
		return
	var placed: int = await _store.open_version(versions[1].path)
	await _settled()
	print("  the older version opened: %d parts, “%s”, own %s" % [placed, _store.title,
		_store.own_file().get_file()])
	_check("a version opened is stall.ldr's model still", placed > 0 and _store.is_own_file(stall))
	_paint(2)
	saved = await _save()
	_check("…and its Save writes stall.ldr, no Market Stall.ldr", saved and not FileAccess.file_exists(other)
		and _store.is_own_file(stall))


## Replace chosen over a file a session wrote apart, saved elsewhere since.
func _case_replace() -> void:
	await _fresh(_small("Castle"), "Castle.ldr")
	_paint(0)
	var keep: String = MODELS + "Keep.ldr"
	_check("a session's file of its own name written", _store.save_file(keep, _store.title))
	var theirs: PackedByteArray = _small("Keep")
	_put(keep, theirs)
	_paint(1)
	var kept: bool = _store.save_as("Keep", true)
	print("  Save as “Keep”, Replace chosen: %s \"%s\"" % [kept, _store.refused.left(120)])
	_check("the person's Replace writes it, and the model is Keep.ldr's", kept and _bytes(keep) != theirs
		and _store.is_own_file(keep))
