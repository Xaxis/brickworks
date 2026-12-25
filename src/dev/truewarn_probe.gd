## The bar says a file's lines won't be kept only when what Save writes
## loses them, judged once an edit's copies have followed (truewarn,
## uxplan15 F3).
##
##   godot --path . --resolution 1920x1080 --script src/dev/truewarn_probe.gd
##   tools/probe.sh truewarn_probe
##
## expert_order.mpd (CRLF, from round fifteen's walk) places its sub-model
## Z Chassis twice: in the truck itself and in its cab. Opened as a browser
## opens a file, Z Chassis#1 entered as a double-click enters it, and a 3024
## put down in it by hand: its copy in the cab follows, Save writes a patch of
## the file (one line added, every line of it kept) and the bar says nothing
## of lines not kept. The walk's bar said "After this change, saving 'Tow
## Truck' writes it afresh: 1 of its file's lines won't be kept · 1 comment",
## said of a write made before the copy had followed, and the export lost
## nothing.
##
## And a change that truly writes a file afresh: a copy of Z Chassis made a
## sub-model of its own (Build › Make this copy unique), no patch saying it.
## The bar's count is the lines of the file what Save writes has not got in
## the same sub-model, parts (written in the model's own words, the change
## among them) and blank lines aside:
## - in expert_order.mpd five STEP lines go, an empty step's and each
##   sub-model's last; the bar said "1 comment", the file's first line, which
##   only the tab's dot's own write (titled Untitled) left out;
## - truewarn_afresh.mpd is the same truck laid out as Brickworks writes a
##   file afresh, its empty step kept: the empty step's STEP goes, and nothing
##   else of it. The bar says 1, and tripdiff.py over what Save writes finds
##   1 lost (looseask's results).
##
## With the autosave on, as in a person's app (a script's run turns it off:
## Main._build_ui): it writes 2.5 s after an edit, with no steps worked out,
## and is the write that speaks first (the looseask review). And:
## - someone else's file with no steps: Brickworks works them out, marked
##   WORKED_STEPS, and a copy made unique the day after said "2 STEP lines"
##   won't be kept of a Save that kept every line (review F1); a part taken
##   off later in that session, with LPub's PLI pair round it, is still said;
## - expert_order.mpd's "a wheels" renamed Wheels: the bar's count is the
##   lines what Save writes has not got, each of its lines matched once
##   (review F4: a STEP line another sub-model kept was matched twice);
## - the walk's edit in a tab opened beside: nothing said (review F3).
extends SceneTree

const FILE := "res://src/dev/fixtures/expert_order.mpd"
const LAID_OUT := "res://src/dev/fixtures/truewarn_afresh.mpd"
const LEFT_OUT := "won't be kept"
## Someone else's shelf with no steps, its bay placed four times, LPub's PLI
## pair round the bay's top brick (the review's, with the pair).
const STEPLESS := """0 FILE shelf.ldr
0 Shelf
0 Name: shelf.ldr
0 Author: Some One [someone]
0 !LDRAW_ORG Unofficial_Model

1 16 0 0 0 1 0 0 0 1 0 0 0 1 bay.ldr
1 16 80 0 0 1 0 0 0 1 0 0 0 1 bay.ldr
1 16 160 0 0 1 0 0 0 1 0 0 0 1 bay.ldr
1 16 240 0 0 1 0 0 0 1 0 0 0 1 bay.ldr

0 FILE bay.ldr
0 Bay
0 Name: bay.ldr
0 Author: Some One [someone]
0 !LDRAW_ORG Unofficial_Model

1 72 0 0 0 1 0 0 0 1 0 0 0 1 3034.dat
1 4 0 -8 0 1 0 0 0 1 0 0 0 1 3001.dat
1 1 0 -32 0 1 0 0 0 1 0 0 0 1 3001.dat
0 !LPUB PLI BEGIN IGN
1 14 0 -56 0 1 0 0 0 1 0 0 0 1 3001.dat
0 !LPUB PLI END
"""

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _bar: ModelBar
## What the bar was told of lines left out, each [words, the frame, an edit
## still to finish its copies (Main._edit_coming)].
var _left: Array = []
## The stores [member _left] hears, by instance id: a tab beside has its own.
var _hooked: Dictionary = {}


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	ShellPrefs.kept_by_a_check = _own_data_folder()
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_rebind()
	print("  the autosave on: %s" % _store.keeps)
	var text: String = FileAccess.get_file_as_string(FILE)
	if _check("%s read (%d lines, CRLF)" % [FILE, text.split("\n").size()], text.contains("\r\n")):
		await _patched(text)
		await _afresh(text, "afresh.mpd")
		await _afresh(FileAccess.get_file_as_string(LAID_OUT), "afresh_laid_out.mpd")
		await _worked()
		await _renamed(text)
		await _beside(text)
	print("")
	print("truewarn probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## The walk's edit: a 3024 in Z Chassis#1, its copy following. A patch, and
## nothing said of lines not kept. Saved once first, as the browser keeps a
## file opened from disk: the tab's dot then writes the model to compare it
## with that save, and wrote it as the part went down, before its copy
## followed at the frame's end.
func _patched(text: String) -> void:
	print("\na 3024 put down in Z Chassis, placed twice")
	await _open(text, "Tow Truck")
	var copies: Array = _copies_of("z chassis")
	if not _check("opened, someone else's file kept: Z Chassis placed %d times %s" % [copies.size(),
			str(copies)], _store.call("_live_source") != null and copies.size() == 2):
		return
	var kept: String = await _save("Tow Truck")
	_check("saved as it opened: the file byte for byte (%d of %d chars)" % [kept.length(), text.length()],
		kept == text)
	var first: String = copies[0]
	var before: Array = [_bricks_under(copies[0]).size(), _bricks_under(copies[1]).size()]
	_left.clear()
	var put: int = await _put_in(first, "3024", 14)
	await _wait_autosave()
	var after: Array = [_bricks_under(copies[0]).size(), _bricks_under(copies[1]).size()]
	_check("a 3024 put down in %s (#%d); its copy follows: %s parts -> %s" % [first, put,
		str(before), str(after)], put != 0 and after == [int(before[0]) + 1, int(before[1]) + 1])
	_check("...the bar says nothing of lines not kept%s" % _said_left(), _left.is_empty())
	var saved: String = _store.saved_text()
	_keep("patched.mpd", saved)
	var trip: Dictionary = _trip(text, saved)
	_check("what Save writes: %s; %s" % ["a patch of the file" if str(_store.get("last_whole")).is_empty()
		else "written whole (%s)" % _store.get("last_whole"), _trip_words(trip)],
		str(_store.get("last_whole")).is_empty() and int(trip["lost"]) == 0
		and int(trip["added"]) == 1 and int(trip["kept"]) == int(trip["lines"]))
	_check("...and still nothing said of lines not kept%s" % _said_left(), _left.is_empty())
	_shell.assemblies.leave_to("")


## A change no patch can say: the cab's copy of Z Chassis made a copy of
## its own (Build › Make this copy unique). The file is written afresh, and
## the bar's count is the lines of the file what Save writes has not got,
## parts and blank lines aside. What Save writes is kept as [param kept] for
## tripdiff.py.
func _afresh(text: String, kept: String) -> void:
	print("\nthe cab's Z Chassis made unique: %s written afresh" % kept)
	await _open(text, "Tow Truck")
	var copies: Array = _copies_of("z chassis")
	if copies.size() != 2:
		_check("Z Chassis placed twice (%s)" % str(copies), false)
		return
	_left.clear()
	var second: String = copies[1]
	# As the menu's Make this copy unique makes it (EditVerbs.make_unique).
	var made: String = _shell.verbs.make_unique(second)
	await _wait_autosave()
	var saved: String = _store.saved_text()
	_keep(kept, saved)
	var whole: String = str(_store.get("last_whole"))
	print("    the file against what Save writes: %s" % _trip_words(_trip(text, saved)))
	var gone: PackedStringArray = _gone(text, saved)
	for line: String in gone:
		print("      not in it: %s" % line)
	var said: int = _said_count()
	_check("%s made unique (%s): what Save writes is written afresh (%s)" % [second, made, whole],
		not made.is_empty() and not whole.is_empty())
	_check("...the bar said %d of the file's lines won't be kept%s; what Save writes has not got %d of them"
		% [said, _said_left(), gone.size()], said == gone.size() and said > 0)


## Someone else's file with no steps of its own (review F1): written afresh,
## its steps are Brickworks', worked out again by each Save, so the
## autosave, which writes none, loses none of them. Opened again and a copy
## made unique, nothing is said; a part taken off later in that session,
## and the LPub pair round it with it, is said.
func _worked() -> void:
	print("\nsomeone else's shelf with no steps: Brickworks works them out")
	await _open(STEPLESS, "Shelf")
	var copies: Array = _copies_of("bay")
	if not _check("opened, Bay placed %d times" % copies.size(), copies.size() == 4):
		return
	_shell.verbs.make_unique(copies[3])
	await _wait_autosave()
	var first: String = _store.saved_text()
	_keep("worked_first.mpd", first)
	_check("its first Save writes it afresh, its steps worked out (%s, %d STEP lines)" % [
		LdrModel.WORKED_META, first.count("0 STEP")], first.contains(LdrModel.WORKED_META)
		and first.count("0 STEP") > 0)
	# The next day: that file opened again, and one more copy made unique.
	await _open(first, "Shelf")
	copies = _copies_of("bay")
	if copies.size() < 2:
		_check("opened again, Bay placed %s" % str(copies), false)
		return
	_left.clear()
	_shell.verbs.make_unique(copies[copies.size() - 1])
	await _wait_autosave()
	var saved: String = _store.saved_text()
	_keep("worked_second.mpd", saved)
	var gone: PackedStringArray = _gone(first, saved)
	_check("opened again, another copy made unique: nothing said%s; what Save writes has not got %d of the file's lines %s"
		% [_said_left(), gone.size(), str(gone)], _left.is_empty() and gone.is_empty())
	# Later in that session, the top brick of a bay taken off, the PLI pair
	# round it left holding nothing.
	copies = _copies_of("bay")
	var yellow: int = 0
	for brick: BrickWorld.Brick in _bricks_under(copies[0]):
		if brick.color_code == 14:
			yellow = brick.id
	_shell.assemblies.enter(copies[0])
	await _frames(4)
	_builder.clear_selection()
	_builder.selection[yellow] = true
	_builder.selection_changed.emit(1)
	await _shell.verbs.press("delete")
	await _wait_autosave()
	var after: String = _store.saved_text()
	_keep("worked_third.mpd", after)
	# Its STEP lines aside: Brickworks worked them out, and works them out
	# afresh at each Save (the brick's own step went with it).
	gone = PackedStringArray(Array(_gone(first, after)).filter(func(line: String) -> bool:
		return line != "0 STEP"))
	_check("later, a bay's top brick taken off (#%d): the bar said %d%s; what Save writes has not got %d of the file's lines %s"
		% [yellow, _said_count(), _said_left(), gone.size(), str(gone)],
		yellow != 0 and gone.size() > 0 and _said_count() == gone.size())
	_shell.assemblies.leave_to("")


## A sub-model renamed (review F4): expert_order.mpd's "a wheels" called
## Wheels, written afresh. The bar's count is what Save writes has not got,
## each line it writes matched once; tripdiff.py reads the same write.
func _renamed(text: String) -> void:
	print("\nexpert_order.mpd's a wheels renamed Wheels")
	await _open(text, "Tow Truck")
	var copies: Array = _copies_of("a wheels")
	if copies.is_empty():
		_check("a wheels placed (%s)" % str(copies), false)
		return
	_left.clear()
	var named: String = _shell.assemblies.rename(copies[0], "Wheels")
	await _wait_autosave()
	var saved: String = _store.saved_text()
	_keep("renamed_sub.mpd", saved)
	var gone: PackedStringArray = _gone(text, saved)
	for line: String in gone:
		print("      not in it: %s" % line)
	_check("renamed %s, written afresh (%s): the bar said %d%s; what Save writes has not got %d of the file's lines"
		% [named, str(_store.get("last_whole")), _said_count(), _said_left(), gone.size()],
		not str(_store.get("last_whole")).is_empty() and gone.size() > 0 and _said_count() == gone.size())


## The walk's edit in a tab opened beside (review F3), its store its own:
## nothing said, and Save a patch.
func _beside(text: String) -> void:
	print("\nexpert_order.mpd opened in a tab beside, a 3024 put in Z Chassis#1")
	var first_store: ModelStore = _store
	if not await _open_file("Tow Truck.mpd", text):
		return
	_rebind()
	var copies: Array = _copies_of("z chassis")
	if not _check("a tab beside, its store its own (%s); Z Chassis placed %d times" % [_store != first_store,
			copies.size()], _store != first_store and copies.size() == 2):
		return
	# Not saved first: in this tab, opened from a file, Save waited on
	# something the probe never answered (two runs held to their 900 s).
	_left.clear()
	var put: int = await _put_in(copies[0], "3024", 14)
	await _wait_autosave()
	var saved: String = _store.saved_text()
	var trip: Dictionary = _trip(text, saved)
	_check("put #%d: nothing said%s; what Save writes: %s, %s" % [put, _said_left(),
		"a patch" if str(_store.get("last_whole")).is_empty() else str(_store.get("last_whole")),
		_trip_words(trip)], put != 0 and _left.is_empty() and str(_store.get("last_whole")).is_empty()
		and int(trip["lost"]) == 0 and int(trip["added"]) == 1)
	_shell.assemblies.leave_to("")


## The model shown now, its store heard and keeping its autosave, as in a
## person's app: a script's run turns the autosave off (Main._build_ui),
## and it is the write that speaks first.
func _rebind() -> void:
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	_store.keeps = true
	if not _hooked.has(_store.get_instance_id()):
		_hooked[_store.get_instance_id()] = true
		_store.lines_left_out.connect(func(words: String) -> void:
			_left.append([words, Engine.get_process_frames(), bool(_main.get("_edit_coming"))]))


## Past the autosave's 2.5 s after an edit, and its write landed.
func _wait_autosave() -> void:
	await _frames(30)
	await create_timer(3.2).timeout
	await _frames(10)


## [param text] written to a file of this run's own and opened as File ›
## Open opens what is chosen: in a tab of its own.
func _open_file(name: String, text: String) -> bool:
	var path: String = ProjectSettings.globalize_path("user://" + name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var by: Builder.Intent = Builder.carry()
	if not await _bar.ask_to_replace("“%s”" % name, by):
		_check("File › Open goes ahead with %s" % name, false)
		return false
	var landed: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(path))
	var placed: int = landed if landed is int else -1
	if not _check("%s opens (%d parts)" % [name, placed], placed > 0):
		return false
	_bar.opened.emit(placed)
	await _frames(20)
	return true


## Each copy of the sub-model [param name] (lower case), by its path, the
## truck's own first.
func _copies_of(name: String) -> Array:
	var out: Array = []
	for path: String in _shell.assemblies.paths():
		var last: String = path.get_slice("/", path.get_slice_count("/") - 1)
		if last.get_slice("#", 0).to_lower() == name:
			out.append(path)
	out.sort_custom(func(a: String, b: String) -> bool:
		return (a.get_slice_count("/") < b.get_slice_count("/")
			or a.get_slice_count("/") == b.get_slice_count("/") and a < b))
	return out


func _bricks_under(path: String) -> Array:
	return _shell.assemblies.bricks_under(path)


## [param part] put down by hand in [param path], entered as a double-click
## enters it: aimed from above at the top of the copy's parts, as the pointer
## aims it, and placed as a click places it. The brick's id, 0 for none.
func _put_in(path: String, part: String, colour: int) -> int:
	_shell.assemblies.enter(path)
	await _frames(4)
	_builder.clear_selection()
	_builder.held_part = part
	_builder.held_color = colour
	var box := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in _bricks_under(path):
		var at: Vector3 = brick.transform.origin
		box = AABB(at, Vector3.ZERO) if first else box.expand(at)
		first = false
	for dx: float in [70.0, -70.0, 50.0, -50.0, 30.0, -30.0, 10.0, -10.0]:
		for dz: float in [-10.0, 10.0, -30.0, -50.0, 30.0, 50.0]:
			var from: Vector3 = Vector3(box.position.x + dx, box.end.y + 300.0, box.position.z + dz)
			_builder.update_preview(from, Vector3.DOWN)
			await process_frame
			if _builder.has_preview() and bool(_builder.get("_ghost_valid")):
				var put: int = _builder.place()
				if put != 0:
					return put
	return 0


## Saved as Save saves it, under [param name]: the text written.
func _save(name: String) -> String:
	var path: String = ModelStore.saved_path(name)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	_store.title = name
	await _bar.call("_on_save")
	await _frames(10)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## How many lines the bar said won't be kept, 0 for none said.
func _said_count() -> int:
	for said: Array in _left:
		var words: String = said[0]
		var at: int = words.find(": ")
		if at >= 0 and words.contains(LEFT_OUT):
			return int(words.substr(at + 2).get_slice(" ", 0))
	return 0


func _said_left() -> String:
	if _left.is_empty():
		return ""
	var out := PackedStringArray()
	for said: Array in _left:
		out.append("“%s” at frame %d%s" % [said[0], said[1], ", its copies still to follow" if said[2] else ""])
	return " (it said %s)" % "; ".join(out)


## The file [param was] against the text [param now], line for line in order
## as tripdiff.py counts them (difflib's opcodes, line ends set aside): how
## many lines the file has, kept, lost and added, and the lines lost.
func _trip(was: String, now: String) -> Dictionary:
	var a: PackedStringArray = was.replace("\r\n", "\n").trim_suffix("\n").split("\n")
	var b: PackedStringArray = now.replace("\r\n", "\n").trim_suffix("\n").split("\n")
	# The longest common subsequence, as a matcher of lines in order keeps them.
	var n: int = a.size()
	var m: int = b.size()
	var table: Array = []
	for i: int in n + 1:
		var row := PackedInt32Array()
		row.resize(m + 1)
		table.append(row)
	for i: int in range(n - 1, -1, -1):
		for j: int in range(m - 1, -1, -1):
			var here: PackedInt32Array = table[i]
			if a[i] == b[j]:
				here[j] = (table[i + 1] as PackedInt32Array)[j + 1] + 1
			else:
				here[j] = maxi((table[i + 1] as PackedInt32Array)[j], here[j + 1])
			table[i] = here
	var kept: int = (table[0] as PackedInt32Array)[0]
	var gone := PackedStringArray()
	var i2: int = 0
	var j2: int = 0
	while i2 < n and j2 < m:
		if a[i2] == b[j2]:
			i2 += 1
			j2 += 1
		elif (table[i2 + 1] as PackedInt32Array)[j2] >= (table[i2] as PackedInt32Array)[j2 + 1]:
			gone.append(a[i2])
			i2 += 1
		else:
			j2 += 1
	while i2 < n:
		gone.append(a[i2])
		i2 += 1
	return {"lines": n, "kept": kept, "lost": n - kept, "added": m - kept, "gone": gone}


## The lines of [param was] that [param now] has not got, parts, blank
## lines and the app's own lines aside (FILE, NOFILE, !BRICKWORKS, ROTSTEP):
## each looked for in its own sub-model ("0 FILE ..."), then those of a
## sub-model not written under its name among the lines left over, each line
## of [param now] matched once. Line ends and spaces between words aside.
static func _gone(was: String, now: String) -> PackedStringArray:
	var have: Dictionary = {}
	var anywhere: Dictionary = {}
	var section: String = ""
	for line: String in now.replace("\r\n", "\n").split("\n"):
		var said: String = _said(line)
		if said.to_upper().begins_with("0 FILE "):
			section = said.substr(7).to_lower()
		if not have.has(section):
			have[section] = {}
		var own: Dictionary = have[section]
		own[said] = int(own.get(said, 0)) + 1
		anywhere[said] = int(anywhere.get(said, 0)) + 1
	var out := PackedStringArray()
	var renamed := PackedStringArray()
	section = ""
	for line: String in was.replace("\r\n", "\n").split("\n"):
		var said: String = _said(line)
		if said.to_upper().begins_with("0 FILE "):
			section = said.substr(7).to_lower()
		var words: PackedStringArray = said.split(" ")
		if said.is_empty() or words.size() < 2 or words[0] != "0" \
				or words[1].to_upper() in ["ROTSTEP", "NOFILE", "FILE", "!BRICKWORKS"]:
			continue
		if not have.has(section):
			renamed.append(said)
			continue
		var own: Dictionary = have[section]
		if int(own.get(said, 0)) > 0:
			own[said] = int(own[said]) - 1
			anywhere[said] = int(anywhere[said]) - 1
		else:
			out.append(said)
	for said: String in renamed:
		if int(anywhere.get(said, 0)) > 0:
			anywhere[said] = int(anywhere[said]) - 1
		else:
			out.append(said)
	return out


static func _said(line: String) -> String:
	return " ".join(line.replace("\t", " ").strip_edges().split(" ", false))


## [param text] kept in shots/truewarn/[param name], for tripdiff.py to read.
func _keep(name: String, text: String) -> void:
	var path: String = ProjectSettings.globalize_path("res://shots/truewarn/" + name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("    written to %s" % path)


func _trip_words(trip: Dictionary) -> String:
	return "%d of the file's %d lines kept, %d lost, %d added" % [trip["kept"], trip["lines"],
		trip["lost"], trip["added"]]


func _open(text: String, name: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	var opened: Dictionary = await _bar.open_text_with_progress(text, name)
	_bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(20)
	_rebind()


## Whether user:// is this run's own (probe.sh's XDG_DATA_HOME), never the
## person's: the autosave writes there.
func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
