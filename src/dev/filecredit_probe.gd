## filecredit (APP_UX15 F7): a file of LDraw's Official Model Repository
## opened from the person's disk is credited to its modeller as the Library's
## own open credits it, and Share says it is someone else's model. Before:
## 10283-1.mpd from disk was offered as "main 2", CC BY 4.0, "crediting you",
## while the file said Orion Pobursky, CCAL 2.0, and so did the Library.
##
## The Library is a few of the index's own entries (taken from the store's
## library/index.json) and their files from vendor/omr/files, kept where the
## desktop keeps what it fetched (ModelLibrary.KEPT): nothing is fetched.
##   disk      10283-1.mpd opened as the web's From a file opens it (no path):
##             credited {by Orion Pobursky, licence CCAL 2.0, its LDraw page,
##             from LDraw's OMR, name "10283-1 NASA Space Shuttle Discovery"};
##             Share offers it under that name, says "LDraw model by Orion
##             Pobursky, CCAL 2.0: someone else's model", its licence CCAL
##             2.0 and not to be chosen, crediting him and never "crediting
##             you", the box "Show who shared it"; Enter's words list it as his.
##   desk      the same file given on the desktop, bound to its path
##             (Main._open_given): credited the same.
##   changed   21002-1 with a tenth of its parts taken out, from disk: credited
##             (the server says changed).
##   nomatch   car.ldr; 10283-1 with its model's FILE renamed; 21002-1 with six
##             tenths of its parts taken out: none credited, Share the
##             person's own form (CC BY 4.0, "crediting you", Show who made it).
##   forged    a credit line naming 10283-1's page typed into a file of 40
##             bricks, and into one called "10283 - main.ldr" inside: none
##             credited, the typed line let go of at the open.
##   library   10283-1 opened from the Library (?library=): credited the same,
##             Share the same.
##   bytes     the save path: 21002-1 from the Library, Saved; from disk (bound)
##             edited and Saved; from disk unedited and Saved; car.ldr from disk
##             edited and Saved. Each file's bytes written to --filecredit-out
##             with the lines each added to the file it came from: the Library
##             open's (the app's own model) carries one CREDIT line; the
##             person's matched file gains its edit alone, no line of the
##             app's, and opened again from disk is credited again; unedited,
##             it is the file byte for byte; car.ldr gains no CREDIT line; a
##             file with a credit line typed in, edited and Saved, keeps that
##             line, gains the edit alone and opened again credits nobody.
##   kept      the web's own copy of 21002-1 from disk (KeepByName), edited
##             and kept again, with no CREDIT line in it, opened from it as
##             File › Open opens it (as a reload brings a tab back): credited
##             again, and exported it is the file and its edit alone; and the
##             same with a typed credit line in the file: nobody.
##   published 346-2 from disk: the text Share publishes carries the credit
##             line, and is tests/fixtures/omr_credit/346-2.from_disk.ldr, which
##             test_modelled_by.py holds the server to (--filecredit-write
##             writes it).
## With --pictures=DIR in a window: DIR/share_<case>_WxH.png.
##
##   tools/probe.sh filecredit_probe
##   godot --headless --path . --script src/dev/filecredit_probe.gd -- [--filecredit-cases=disk,...]
extends "res://src/dev/doctabs_probe.gd"

const FILES := "res://vendor/omr/files/"
const CAR := "res://models/car.ldr"
const FIXTURE := "res://tests/fixtures/omr_credit/346-2.from_disk.ldr"
const FROM := "LDraw's Official Model Repository"
## The store's library/index.json entries for the models here.
const ENTRIES: Array = [
	{"id": "omr-10283-1", "kind": "set", "set": "10283-1", "name": "NASA Space Shuttle Discovery",
		"theme": "Icons", "year": 2021, "parts": 2346, "box": 2351, "file": "library/omr/10283-1.mpd",
		"cover": "library/covers/omr-10283-1.webp", "author": "Orion Pobursky", "licence": "CCAL 2.0",
		"page": "https://library.ldraw.org/omr/sets/1443", "alternate_of": null},
	{"id": "omr-21002-1", "kind": "set", "set": "21002-1", "name": "Empire State Building",
		"theme": "Architecture", "year": 2009, "parts": 77, "box": 77, "file": "library/omr/21002-1.mpd",
		"cover": "library/covers/omr-21002-1.webp", "author": "Orion Pobursky", "licence": "CCAL 2.0",
		"page": "https://library.ldraw.org/omr/sets/11", "alternate_of": null},
	{"id": "omr-346-2", "kind": "set", "set": "346-2", "name": "House with Car",
		"theme": "LEGOLAND® > Building", "year": 1969, "parts": 165, "box": 167,
		"file": "library/omr/346-2.mpd", "cover": "library/covers/omr-346-2.webp",
		"author": "Marc Giraudet", "licence": "CCAL 2.0",
		"page": "https://library.ldraw.org/omr/sets/1024", "alternate_of": null},
]
const SHUTTLE := {"by": "Orion Pobursky", "licence": "CCAL 2.0", "page": "https://library.ldraw.org/omr/sets/1443",
	"from": FROM, "name": "10283-1 NASA Space Shuttle Discovery"}
const TYPED := "0 !BRICKWORKS CREDIT {\"by\":\"Orion Pobursky\",\"from\":\"LDraw's Official Model Repository\",\"licence\":\"CCAL 2.0\",\"page\":\"https://library.ldraw.org/omr/sets/1443\"}"

var _out: String = ""
var _write_fixture: bool = false
var _work: String = ""


func _initialize() -> void:
	_cases = PackedStringArray(["disk", "desk", "changed", "nomatch", "forged", "library", "kept", "hold", "follow", "bytes",
		"published", "cost"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--filecredit-cases="):
			_cases = arg.trim_prefix("--filecredit-cases=").split(",", false)
		elif arg.begins_with("--filecredit-out="):
			_out = arg.trim_prefix("--filecredit-out=")
		elif arg == "--filecredit-write":
			_write_fixture = true
	if _out.is_empty():
		_out = OS.get_user_data_dir().path_join("filecredit probe out")
	_work = OS.get_user_data_dir().path_join("filecredit files")
	DirAccess.make_dir_recursive_absolute(_out)
	DirAccess.make_dir_recursive_absolute(_work)
	super._initialize()


func _store() -> ModelStore:
	return _main.get("_store")


## The Library as the store has it for these models, read already, each file
## kept where a fetch keeps it.
func _library_ready() -> void:
	var library: ModelLibrary = _main.get("_model_library")
	if not (library.get("_by_id") as Dictionary).has("omr-10283-1"):
		library.set("_models", library.shelved(ENTRIES, PackedStringArray()))
	for entry: Dictionary in ENTRIES:
		var kept: String = ModelLibrary.KEPT + str(entry["file"]).trim_prefix(ModelLibrary.ROOT)
		DirAccess.make_dir_recursive_absolute(kept.get_base_dir())
		var file: FileAccess = FileAccess.open(kept, FileAccess.WRITE)
		file.store_buffer(FileAccess.get_file_as_bytes(FILES + str(entry["file"]).get_file()))
		file.close()


## Until the open's check against the Library is over (Main.crediting), at
## most 30 s.
func _credited() -> void:
	await _frames(2)
	var until: int = Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < until:
		var under_way: Variant = _main.get("crediting")
		if under_way == null or int(under_way) == 0:
			break
		await process_frame
	await _frames(3)


## [param text] opened as the web's From a file opens one, called [param name].
func _open_text(text: String, name: String) -> void:
	await _library_ready()
	await _bar.call("_open_file_text", text, name, "")
	await _settled()
	await _credited()


func _open_file(path: String) -> void:
	var made: Dictionary = ModelFilePicker.read(FileAccess.get_file_as_bytes(path), path.get_file(),
		_store().library)
	await _open_text(str(made["text"]), path.get_file())


## [param text] written as a file of the person's at [param name] in the run's folder.
func _file_of(name: String, text: String) -> String:
	var path: String = _work.path_join(name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	_write(path, text)
	return path


## [param text] with [param share] of its part lines taken out, from the first.
static func _without(text: String, share: float) -> String:
	var lines: PackedStringArray = text.split("\n")
	var parts: Array = []
	for n: int in lines.size():
		if lines[n].strip_edges().begins_with("1 ") and lines[n].strip_edges().to_lower().ends_with(".dat"):
			parts.append(n)
	var cut: Dictionary = {}
	for n: int in int(parts.size() * share):
		cut[parts[n]] = true
	var out := PackedStringArray()
	for n: int in lines.size():
		if not cut.has(n):
			out.append(lines[n])
	return "\n".join(out)


func _credit_said(credit: Dictionary) -> String:
	return JSON.stringify(credit) if not credit.is_empty() else "none"


## The Share panel opened on the model shown, as File › Share opens it signed
## out, without its publish (Main._share_panel's own open).
func _share() -> SharePanel:
	var panel: SharePanel = _main.get("_share_panel")
	if not panel.visible:
		panel.open()
	await _frames(20)
	await _held(panel)
	return panel


## Until Share's hold of the model as it is now is over (SharePanel.holding),
## at most 30 s.
func _held(panel: SharePanel) -> void:
	var until: int = Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < until and int(panel.get("holding") if panel.get("holding") != null else 0) > 0:
		await process_frame
	await _frames(3)


func _close_share() -> void:
	var panel: SharePanel = _main.get("_share_panel_made")
	if panel != null and panel.visible:
		panel.open()
	await _frames(4)


## Share as it is for a model of someone else's: its name, modeller and licence.
func _share_theirs(what: String, name: String, by: String, licence: String) -> void:
	var panel: SharePanel = await _share()
	var field: LineEdit = panel.get("_name")
	var modelled: Label = panel.get("_modelled")
	var licence_button: OptionButton = panel.get("_licence")
	var licence_field: BwField = panel.get("_licence_field")
	var credit_box: CheckBox = panel.get("_credit")
	var said: String = modelled.text if modelled != null else ""
	_check("%s: Share offers it as \"%s\" (%s)" % [what, name, field.text], field.text == name)
	_check("...says \"%s\" (%s)" % [said, "shown" if modelled != null and modelled.is_visible_in_tree() else "not shown"],
		modelled != null and modelled.is_visible_in_tree() and said.contains("LDraw model by %s, %s" % [by, licence])
		and said.contains("someone else's model"))
	_check("...its licence %s and not to be chosen (%s, %s), crediting %s: \"%s\"" % [licence,
		licence_button.text, "fixed" if licence_button.disabled else "a choice", by, licence_field.help],
		licence_button.text == licence and licence_button.disabled and licence_field.help.contains("crediting " + by)
		and not licence_field.help.contains("crediting you"))
	_check("...sent as the site's id for it (%s)" % panel.call("_licence_id"), panel.call("_licence_id") == "cc-by-2.0")
	_check("...the box for the sharer's name says \"%s\"" % credit_box.text, credit_box.text == "Show who shared it")
	await _picture("share_" + what.get_slice(" ", 0))
	await _close_share()


## Share as it is for the person's own model: CC BY 4.0, crediting them.
func _share_own(what: String) -> void:
	var panel: SharePanel = await _share()
	var modelled: Label = panel.get("_modelled")
	var licence_button: OptionButton = panel.get("_licence")
	var licence_field: BwField = panel.get("_licence_field")
	var credit_box: CheckBox = panel.get("_credit")
	_check("%s: Share is the person's own form (%s; %s, %s: \"%s\"; %s)" % [what,
		"no credit line" if modelled == null or not modelled.visible else modelled.text, licence_button.text,
		"a choice" if not licence_button.disabled else "fixed", licence_field.help, credit_box.text],
		(modelled == null or not modelled.visible) and licence_button.text == "CC BY 4.0"
		and not licence_button.disabled and licence_field.help.contains("crediting you")
		and credit_box.text == "Show who made it")
	await _close_share()


func _case_disk() -> void:
	await _open_file(FILES + "10283-1.mpd")
	var credit: Dictionary = _store().credit
	_check("10283-1.mpd from disk: credited %s" % _credit_said(credit), credit == SHUTTLE)
	var said: String = (_bar.get("_status") as Label).text
	_check("...the status bar says so: \"%s\"" % said,
		said.contains("10283-1 NASA Space Shuttle Discovery, LDraw model by Orion Pobursky, CCAL 2.0"))
	await _share_theirs("disk 10283-1.mpd", "10283-1 NASA Space Shuttle Discovery", "Orion Pobursky", "CCAL 2.0")


func _case_desk() -> void:
	await _library_ready()
	var path: String = _file_of("10283-1.mpd", FileAccess.get_file_as_string(FILES + "10283-1.mpd"))
	await _main.call("_open_given", path)
	await _settled()
	await _credited()
	var credit: Dictionary = _store().credit
	_check("10283-1.mpd given on the desktop, bound to %s: credited %s" % [_store().file_opened,
		_credit_said(credit)], credit == SHUTTLE and _store().file_opened == path)
	await _share_theirs("desk 10283-1.mpd", "10283-1 NASA Space Shuttle Discovery", "Orion Pobursky", "CCAL 2.0")


func _case_changed() -> void:
	var text: String = _without(FileAccess.get_file_as_string(FILES + "21002-1.mpd"), 0.1)
	await _open_text(text, "21002-1.mpd")
	var credit: Dictionary = _store().credit
	_check("21002-1 a tenth of its parts out, from disk: credited %s" % _credit_said(credit),
		str(credit.get("by", "")) == "Orion Pobursky" and str(credit.get("page", "")).ends_with("/sets/11"))


func _case_nomatch() -> void:
	await _open_file(CAR)
	_check("car.ldr from disk: credited %s" % _credit_said(_store().credit), _store().credit.is_empty())
	await _share_own("car.ldr")
	var shuttle: String = FileAccess.get_file_as_string(FILES + "10283-1.mpd")
	await _open_text(shuttle.replace("0 FILE 10283 - main.ldr", "0 FILE shuttle.ldr"), "shuttle.mpd")
	_check("10283-1 its model's FILE renamed shuttle.ldr: credited %s" % _credit_said(_store().credit),
		_store().credit.is_empty())
	await _open_text(_without(FileAccess.get_file_as_string(FILES + "21002-1.mpd"), 0.6), "21002-1.mpd")
	_check("21002-1 six tenths of its parts out, from disk: credited %s" % _credit_said(_store().credit),
		_store().credit.is_empty())


func _case_forged() -> void:
	var bricks: String = ""
	for x: int in 40:
		bricks += "1 4 %d 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" % (x * 20)
	await _open_text("0 FILE my castle.ldr\n" + TYPED + "\n0 My castle\n" + bricks, "castle.mpd")
	_check("a typed credit over 40 bricks of its own: credited %s" % _credit_said(_store().credit),
		_store().credit.is_empty())
	await _share_own("typed credit")
	await _open_text("0 FILE 10283 - main.ldr\n" + TYPED + "\n0 main\n" + bricks, "10283-1.mpd")
	_check("...and in a file called \"10283 - main.ldr\" inside, named 10283-1.mpd: credited %s"
		% _credit_said(_store().credit), _store().credit.is_empty())


func _case_library() -> void:
	await _library_ready()
	_main.set("_from_library", "omr-10283-1")
	await _main.call("_maybe_open_library")
	await _settled()
	var credit: Dictionary = _store().credit
	_check("10283-1 from the Library: credited %s" % _credit_said(credit), credit == SHUTTLE)
	await _share_theirs("library 10283-1", "10283-1 NASA Space Shuttle Discovery", "Orion Pobursky", "CCAL 2.0")


## [param path]'s lines not in [param original]'s, and how many of its lines are gone.
func _added(path: String, original: String) -> Dictionary:
	var now: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	var was: PackedStringArray = FileAccess.get_file_as_string(original).split("\n")
	var added := PackedStringArray()
	for line: String in now:
		if not was.has(line):
			added.append(line.strip_edges())
	var gone: int = 0
	for line: String in was:
		if not now.has(line):
			gone += 1
	return {"added": added, "gone": gone, "same": FileAccess.get_file_as_bytes(path) == FileAccess.get_file_as_bytes(original)}


func _keep_bytes(name: String, path: String, original: String) -> Dictionary:
	var said: Dictionary = _added(path, original)
	var copy: String = _out.path_join(name)
	_write(copy, FileAccess.get_file_as_string(path))
	var report: String = "%s: %d bytes (was %d), byte for byte %s; lines added %s; lines gone %d\n" % [name,
		FileAccess.get_file_as_bytes(path).size(), FileAccess.get_file_as_bytes(original).size(), said["same"],
		JSON.stringify(said["added"]), said["gone"]]
	var log: FileAccess = FileAccess.open(_out.path_join("bytes.txt"), FileAccess.READ_WRITE) \
		if FileAccess.file_exists(_out.path_join("bytes.txt")) else FileAccess.open(_out.path_join("bytes.txt"), FileAccess.WRITE)
	log.seek_end()
	log.store_string(report)
	log.close()
	print("        " + report.strip_edges())
	return said


static func _credit_lines(added: PackedStringArray) -> PackedStringArray:
	return PackedStringArray(Array(added).filter(func(line: String) -> bool:
		return line.begins_with("0 !BRICKWORKS CREDIT ")))


func _case_bytes() -> void:
	if FileAccess.file_exists(_out.path_join("bytes.txt")):
		DirAccess.remove_absolute(_out.path_join("bytes.txt"))
	var original: String = FILES + "21002-1.mpd"
	# From the Library, Saved as Save writes a model with no file of its own.
	await _library_ready()
	_main.set("_from_library", "omr-21002-1")
	await _main.call("_maybe_open_library")
	await _settled()
	var store: ModelStore = _store()
	var name: String = _bar.model_name()
	var saved: bool = store.save_as(name, false, store.save_target(name))
	await _settled()
	var library: Dictionary = _keep_bytes("library_21002-1_saved.mpd", store.known_path(), original)
	var library_credit: PackedStringArray = _credit_lines(library["added"])
	_check("21002-1 from the Library, Saved (%s): one CREDIT line, %s" % [saved, library_credit],
		saved and library_credit.size() == 1 and library_credit[0].contains("\"by\":\"Orion Pobursky\""))
	# From disk, bound, edited and Saved.
	var edited_path: String = _file_of("edited/21002-1.mpd", FileAccess.get_file_as_string(original))
	await _main.call("_open_given", edited_path)
	await _settled()
	await _credited()
	await _touch_first()
	await _bar.call("_on_save", _store().model_now())
	await _settled()
	var edited: Dictionary = _keep_bytes("disk_21002-1_edited_saved.mpd", edited_path, original)
	var added: PackedStringArray = edited["added"]
	_check("21002-1 from disk (credited), edited, Saved: the person's file gains the edit alone, no line of the app's (%s)"
		% added, added.size() == 1 and added[0].begins_with("1 4 ") and int(edited["gone"]) == 0)
	# Its credit is the Library's at each open, never a line in their file.
	var again: String = _file_of("again/21002-1.mpd", FileAccess.get_file_as_string(edited_path))
	await _main.call("_open_given", again)
	await _settled()
	await _credited()
	_check("...that file opened again from disk: credited again (%s)" % _credit_said(_store().credit),
		str(_store().credit.get("by", "")) == "Orion Pobursky")
	# From disk, bound, unedited and Saved.
	var same_path: String = _file_of("unedited/21002-1.mpd", FileAccess.get_file_as_string(original))
	await _main.call("_open_given", same_path)
	await _settled()
	await _credited()
	await _bar.call("_on_save", _store().model_now())
	await _settled()
	var unedited: Dictionary = _keep_bytes("disk_21002-1_unedited_saved.mpd", same_path, original)
	_check("21002-1 from disk, unedited, Saved: the file byte for byte (credited %s)" % _credit_said(_store().credit),
		bool(unedited["same"]) and not _store().credit.is_empty())
	# Not matched: car.ldr from disk, bound, edited and Saved.
	var car_path: String = _file_of("car/car.ldr", FileAccess.get_file_as_string(CAR))
	await _main.call("_open_given", car_path)
	await _settled()
	await _credited()
	await _touch_first()
	await _bar.call("_on_save", _store().model_now())
	await _settled()
	var car: Dictionary = _keep_bytes("disk_car_edited_saved.ldr", car_path, CAR)
	_check("car.ldr from disk, edited, Saved: no CREDIT line (%s)" % _credit_lines(car["added"]),
		_credit_lines(car["added"]).is_empty())
	# Forged: a credit line naming 10283-1 typed into a file of 40 bricks,
	# from disk, bound, edited and Saved, then opened again: their file keeps
	# the line they typed and gains the edit alone, and credits nobody.
	var bricks: String = ""
	for x: int in 40:
		bricks += "1 4 %d 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" % (x * 20)
	var typed: String = "0 FILE castle.ldr\n" + TYPED + "\n0 Castle\n" + bricks
	var typed_original: String = _file_of("forged_original/castle.ldr", typed)
	var typed_path: String = _file_of("forged/castle.ldr", typed)
	await _main.call("_open_given", typed_path)
	await _settled()
	await _credited()
	var opened_credit: String = _credit_said(_store().credit)
	await _touch_first()
	await _bar.call("_on_save", _store().model_now())
	await _settled()
	var forged: Dictionary = _keep_bytes("disk_forged_castle_edited_saved.ldr", typed_path, typed_original)
	var forged_added: PackedStringArray = forged["added"]
	_check("a typed credit line from disk (credited %s), edited, Saved: their file gains the edit alone (%s), %d lines gone"
		% [opened_credit, forged_added, int(forged["gone"])], opened_credit == "none" and forged_added.size() == 1
		and forged_added[0].begins_with("1 4 ") and int(forged["gone"]) == 0)
	var typed_again: String = _file_of("forged_again/castle.ldr", FileAccess.get_file_as_string(typed_path))
	await _main.call("_open_given", typed_again)
	await _settled()
	await _credited()
	_check("...that file opened again from disk: credited %s" % _credit_said(_store().credit), _store().credit.is_empty())


## The web's own copy of a file from disk (KeepByName, as a pause keeps it),
## edited and kept again, then opened from it as File › Open opens a saved
## model, as a reload brings the tab back: credited still.
func _case_kept() -> void:
	await _open_file(FILES + "21002-1.mpd")
	_check("21002-1.mpd from disk (web): credited %s" % _credit_said(_store().credit), not _store().credit.is_empty())
	_main.set("keep_for_probe", true)
	await (_main.get("_keep_by_name") as Node).call("look", true)
	await _settled()
	await _touch_first()
	await (_main.get("_keep_by_name") as Node).call("look", true)
	await _settled()
	var kept: String = ModelStore.saved_path("21002-1")
	var there: bool = FileAccess.file_exists(kept)
	var said: Dictionary = _keep_bytes("web_kept_21002-1.mpd", kept, FILES + "21002-1.mpd") \
		if there else {"added": PackedStringArray()}
	_check("...kept by its name, edited, kept again (%s), with no CREDIT line: its lines of the app's %s" % [kept,
		said["added"]], there and _credit_lines(said["added"]).is_empty())
	if not there:
		return
	var by: Builder.Intent = Builder.carry()
	await _bar.ask_to_replace("“21002-1”", by)
	var landed: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(kept))
	_store().named_as_saved(kept, "21002-1", landed if landed is int else 0)
	await _settled()
	await _credited()
	_check("...opened again from the app's copy as File › Open opens it: credited %s" % _credit_said(_store().credit),
		str(_store().credit.get("by", "")) == "Orion Pobursky")
	# Given back (File › Export): the person's file with their edit, and no
	# line of the app's, its credit the copy's alone (filename_probe's bar).
	var folder: String = _work.path_join("exported")
	DirAccess.make_dir_recursive_absolute(folder)
	var offered: String = SubmodelFile.named(_bar.model_name(), _bar.ldraw_extension())
	if FileAccess.file_exists(folder.path_join(offered)):
		DirAccess.remove_absolute(folder.path_join(offered))
	print("        export: %s" % await _bar.export_now(folder))
	var given: Dictionary = _keep_bytes("web_kept_21002-1_exported.mpd", folder.path_join(offered),
		FILES + "21002-1.mpd")
	var given_added: PackedStringArray = given["added"]
	_check("...exported as %s: the file and its edit alone, no line of the app's (%s)" % [offered, given_added],
		given_added.size() == 1 and given_added[0].begins_with("1 4 ") and int(given["gone"]) == 0)
	# A typed credit line in a file of bricks, kept by its name, its copy opened.
	var bricks: String = ""
	for x: int in 40:
		bricks += "1 4 %d 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" % (x * 20)
	await _open_text("0 FILE castle.ldr\n" + TYPED + "\n0 Castle\n" + bricks, "castle.mpd")
	await (_main.get("_keep_by_name") as Node).call("look", true)
	await _settled()
	var castle: String = ModelStore.saved_path("castle")
	var castle_kept: bool = FileAccess.file_exists(castle)
	_check("a typed credit line, kept by its name (%s, %s): credited %s" % [castle, "kept" if castle_kept else "not kept",
		_credit_said(_store().credit)], castle_kept and _store().credit.is_empty())
	if not castle_kept:
		return
	var by_again: Builder.Intent = Builder.carry()
	await _bar.ask_to_replace("“castle”", by_again)
	var placed: Variant = await Builder.on_wait(by_again, _bar.open_with_progress.bind(castle))
	_store().named_as_saved(castle, "castle", placed if placed is int else 0)
	await _settled()
	await _credited()
	# The line is the file's own, and every copy keeps it (creditreview: the
	# web's copy lost it, and so did its export).
	var copy_keeps: bool = FileAccess.get_file_as_string(castle).contains(TYPED)
	_check("...its copy keeps the line the file had (%s), opened again: credited %s" % ["kept" if copy_keeps
		else "gone", _credit_said(_store().credit)], copy_keeps and _store().credit.is_empty())
	var castle_folder: String = _work.path_join("exported_castle")
	DirAccess.make_dir_recursive_absolute(castle_folder)
	var castle_offered: String = SubmodelFile.named(_bar.model_name(), _bar.ldraw_extension())
	if FileAccess.file_exists(castle_folder.path_join(castle_offered)):
		DirAccess.remove_absolute(castle_folder.path_join(castle_offered))
	print("        export: %s" % await _bar.export_now(castle_folder))
	var castle_given: String = FileAccess.get_file_as_string(castle_folder.path_join(castle_offered))
	_keep_bytes("web_kept_castle_exported.mpd", castle_folder.path_join(castle_offered), castle)
	_check("...exported (%s): the line the file had is in it" % castle_offered, castle_given.contains(TYPED))


## Changed past holding after its open: 21002-1.mpd from disk, credited, then
## six tenths of its parts taken off in the app. Share is the person's own
## form, its licence theirs to choose and CC BY 4.0 sent, never "its page
## credits them" with CCAL locked over a model the site would not hold.
func _case_hold() -> void:
	await _open_file(FILES + "21002-1.mpd")
	_check("21002-1.mpd from disk: credited %s" % _credit_said(_store().credit),
		str(_store().credit.get("by", "")) == "Orion Pobursky")
	var builder: Builder = _main.get("_builder")
	var scenery: Dictionary = _store().scenery
	var ids: Array = []
	for brick: BrickWorld.Brick in _store().world.bricks():
		if not scenery.has(brick.id):
			ids.append(brick.id)
	var off: int = int(ids.size() * 0.6)
	Builder.by(Builder.carry(), func() -> int:
		for n: int in off:
			builder.remove_brick_id(int(ids[n]))
		return off)
	await _settled()
	var panel: SharePanel = await _share()
	var modelled: Label = panel.get("_modelled")
	var licence_button: OptionButton = panel.get("_licence")
	_check("...%d of its %d parts taken off: Share is the person's own form (%s; %s, %s), sending %s" % [off, ids.size(),
		"no credit line" if modelled == null or not modelled.visible else modelled.text, licence_button.text,
		"a choice" if not licence_button.disabled else "fixed", panel.call("_licence_id")],
		(modelled == null or not modelled.visible) and not licence_button.disabled
		and panel.call("_licence_id") == "cc-by-4.0")
	await _close_share()


## Share up when the open's check lands: the form follows the credit then
## (ModelStore.credit_changed), and when the credit goes with its licence
## shown (the menu's fourth item), CC BY 4.0 is sent, never All rights
## reserved. The check is made to land with Share up: its credit let go of,
## Share opened on the person's own form, then the check run again.
func _case_follow() -> void:
	var text: String = FileAccess.get_file_as_string(FILES + "21002-1.mpd")
	await _open_text(text, "21002-1.mpd")
	_let_go()
	var panel: SharePanel = await _share()
	var licence_button: OptionButton = panel.get("_licence")
	var modelled: Label = panel.get("_modelled")
	var before: String = "%s, %s" % [licence_button.text, "fixed" if licence_button.disabled else "a choice"]
	# A name typed meanwhile is the person's, kept when the credit lands.
	var field: LineEdit = panel.get("_name")
	field.text = "My Empire State"
	field.text_changed.emit(field.text)
	await _main.call("_credit_from_disk", _store(), text, "21002-1.mpd")
	await _held(panel)
	_check("Share up (%s) as the check lands: it follows, %s, %s, sending %s, the name typed kept (%s)" % [before,
		licence_button.text, "fixed" if licence_button.disabled else "a choice", panel.call("_licence_id"), field.text],
		licence_button.text == "CCAL 2.0" and licence_button.disabled and modelled != null and modelled.visible
		and panel.call("_licence_id") == "cc-by-2.0" and field.text == "My Empire State")
	# Opened again on the credited model, its licence shown as the menu's
	# fourth item; then the credit goes while it is up.
	await _close_share()
	panel = await _share()
	licence_button = panel.get("_licence")
	modelled = panel.get("_modelled")
	_let_go()
	await _frames(4)
	_check("...the credit let go of with its licence shown: %s, %s, sending %s" % [licence_button.text,
		"fixed" if licence_button.disabled else "a choice", panel.call("_licence_id")],
		not licence_button.disabled and panel.call("_licence_id") == "cc-by-4.0"
		and (modelled == null or not modelled.visible))
	await _close_share()


## The model's Library credit let go of, as an open lets go of one it cannot hold.
func _let_go() -> void:
	_store().set("credit_given", false)
	_store().set("credit_needs", {})
	_store().credit = {}


## The staged library's index (tools/library_build.py stage), for the cases
## on the real 1,575 models; said and skipped when it is not there.
const REAL_INDEX := "/mnt/Projects/brickworks/bench/results/library-2026-10-26/library/index.json"


func _real_models() -> Array:
	if not FileAccess.file_exists(REAL_INDEX):
		return []
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(REAL_INDEX))
	if not read is Dictionary or not (read as Dictionary).get("models") is Array:
		return []
	# Shelved by a library of its own: the app's has this probe's three models
	# shelved already, and a shelf takes each id once.
	var shelf := ModelLibrary.new()
	var models: Array = shelf.shelved((read as Dictionary)["models"], PackedStringArray())
	shelf.free()
	return models


## A library of [param models] that reaches no store: what it reads of a
## model's file is the repository's own (vendor/omr), counted all the same.
func _bare_library(models: Array) -> ModelLibrary:
	var library := ModelLibrary.new()
	root.add_child(library)
	library.set("_models", models)
	return library


## [param entry] as an index with what a file is held to it by says it
## (tools/library_build.py: its name inside, its bytes' hash, its parts).
static func _with_fields(entry: Dictionary) -> Dictionary:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(FILES + str(entry["file"]).get_file())
	var text: String = bytes.get_string_from_utf8()
	var out: Dictionary = entry.duplicate()
	out["inside"] = LibraryCredit.name_inside(text)
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	out["sha16"] = hashing.finish().hex_encode().left(16)
	var all: int = 0
	var needs: Dictionary = LibraryCredit.needs(text)
	for key: String in needs:
		all += int(needs[key])
	out["needs"] = all
	return out


## Bytes of Library files a find reads for [param text], with [param models].
func _bytes_read(models: Array, text: String, file_name: String) -> Array:
	var library: ModelLibrary = _bare_library(models)
	var before: int = LibraryCredit.read_bytes
	var found: Dictionary = await LibraryCredit.find(library, text, file_name)
	var read: int = LibraryCredit.read_bytes - before
	library.queue_free()
	return [read, found]


## What a check costs, on the real index, before (an index as the store keeps
## it now, with no name inside, hash or count) and after (one that has them):
## "8448 - main.ldr" held to none of the five 8448-1 models, and 8466-1.mpd
## as LDraw has it. Then candidates over the real 1,575, the names that ask
## the index at all, and a library that cannot be reached.
func _case_cost() -> void:
	var real: Array = _real_models()
	if real.is_empty():
		print("  --    no staged index at %s: the real library's cases not run" % REAL_INDEX)
		return
	_check("the staged index read: %d models" % real.size(), real.size() > 1500)
	var bricks: String = ""
	for x: int in 40:
		bricks += "1 4 %d 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" % (x * 20)
	var mine: String = "0 FILE 8448 - main.ldr\n0 Main\n" + bricks
	var family: Array = LibraryCredit.candidates(real, "8448 - main.ldr", "mine.ldr")
	_check("\"8448 - main.ldr\" in mine.ldr is held to the 8448 family: %s" % ", ".join(family.map(
		func(e: Dictionary) -> String: return str(e["id"]))), family.size() == 5)
	var fielded: Array = real.map(func(e: Dictionary) -> Dictionary:
		return _with_fields(e) if str(e["set"]).begins_with("8448-") or str(e["id"]) == "omr-8466-1" else e)
	var old_read: Array = await _bytes_read(real, mine, "mine.ldr")
	var new_read: Array = await _bytes_read(fielded, mine, "mine.ldr")
	_check("...held to none: %.1f MB read by an index without counts, %.1f MB with them" % [int(old_read[0]) / 1e6,
		int(new_read[0]) / 1e6], (old_read[1] as Dictionary).is_empty() and (new_read[1] as Dictionary).is_empty()
		and int(new_read[0]) == 0 and int(old_read[0]) > 50000000)
	var shuttle: String = FileAccess.get_file_as_bytes(FILES + "8466-1.mpd").get_string_from_utf8()
	old_read = await _bytes_read(real, shuttle, "8466-1.mpd")
	new_read = await _bytes_read(fielded, shuttle, "8466-1.mpd")
	_check("8466-1.mpd as LDraw has it: %.1f MB read without the hash, %.1f MB with it, credited %s and %s" % [
		int(old_read[0]) / 1e6, int(new_read[0]) / 1e6,
		str(((old_read[1] as Dictionary).get("entry", {}) as Dictionary).get("id", "none")),
		str(((new_read[1] as Dictionary).get("entry", {}) as Dictionary).get("id", "none"))],
		int(new_read[0]) == 0 and str(((new_read[1] as Dictionary).get("entry", {}) as Dictionary).get("id", "")) == "omr-8466-1"
		and str(((old_read[1] as Dictionary).get("entry", {}) as Dictionary).get("id", "")) == "omr-8466-1")
	# Candidates over the real index: the file's own first, then its family in
	# the index's order; at most 8 of one page's (10183's 20 share one page).
	var own: Array = LibraryCredit.candidates(real, "10283 - main.ldr", "10283-1.mpd")
	_check("10283-1.mpd's candidates begin with its own: %s" % (str(own[0]["id"]) if not own.is_empty() else "none"),
		not own.is_empty() and str(own[0]["id"]) == "omr-10283-1")
	var big: Array = LibraryCredit.candidates(real, "10183 - main.ldr", "mine.ldr")
	var pages: Dictionary = {}
	for entry: Dictionary in big:
		pages[entry["page"]] = int(pages.get(entry["page"], 0)) + 1
	var in_order: bool = true
	var last: int = -1
	for entry: Dictionary in big:
		var at: int = real.find(entry)
		in_order = in_order and at > last
		last = at
	_check("10183's 20 models on one page: %d tried, %s a page, in the index's order (%s)" % [big.size(),
		str(pages.values()), in_order], big.size() == LibraryCredit.MOST_CANDIDATES
		and pages.values().max() <= LibraryCredit.MOST_CANDIDATES and in_order and big.size() <= LibraryCredit.MOST_TRIED)
	# Only names the repository gives ask the index at all.
	var named: Dictionary = {}
	for name: String in ["10283-1.mpd", "8024-1_120270---Racer.mpd", "001.ldr", "2024-12-27 house.ldr", "car.ldr"]:
		named[name] = LibraryCredit.file_named(name)
	_check("names that ask the index: %s" % JSON.stringify(named), named == {"10283-1.mpd": true,
		"8024-1_120270---Racer.mpd": true, "001.ldr": false, "2024-12-27 house.ldr": false, "car.ldr": false})
	# A library that cannot be reached: no credit, said in seconds.
	var kept_index: String = ModelLibrary.KEPT + "index.json"
	var aside: String = kept_index + ".aside"
	if FileAccess.file_exists(kept_index):
		DirAccess.rename_absolute(kept_index, aside)
	var away := ModelLibrary.new()
	root.add_child(away)
	var began: int = Time.get_ticks_msec()
	var unreached: Dictionary = await LibraryCredit.find(away, FileAccess.get_file_as_string(FILES + "21002-1.mpd"),
		"21002-1.mpd")
	var took: int = Time.get_ticks_msec() - began
	away.queue_free()
	if FileAccess.file_exists(aside):
		DirAccess.rename_absolute(aside, kept_index)
	_check("the library out of reach: credited %s in %d ms, nothing under way after (%d)" % [
		"nobody" if unreached.is_empty() else "someone", took, LibraryCredit.under_way],
		unreached.is_empty() and took < 30000 and LibraryCredit.under_way == 0)


func _case_published() -> void:
	await _open_file(FILES + "346-2.mpd")
	var store: ModelStore = _store()
	_check("346-2.mpd from disk: credited %s" % _credit_said(store.credit),
		str(store.credit.get("by", "")) == "Marc Giraudet")
	# What Share's publish writes of it, as SharePanel._publish does.
	var name: String = _bar.model_name()
	var model: String = await store.text_for_file(name, "Writing it for its link…")
	if not store.credit.is_empty():
		model = ModelStore.with_share(model, "", "", 0, store.credit)
	_write(_out.path_join("346-2.from_disk.ldr"), model)
	if _write_fixture:
		_write(ProjectSettings.globalize_path(FIXTURE), model)
	var fixture: String = FileAccess.get_file_as_string(FIXTURE)
	_check("...the text Share publishes carries its CREDIT line, and is the server's fixture (%d bytes, %d)"
		% [model.length(), fixture.length()], model.contains("\n0 !BRICKWORKS CREDIT {") and model == fixture)
