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
extends SceneTree

const FILE := "res://src/dev/fixtures/expert_order.mpd"
const LAID_OUT := "res://src/dev/fixtures/truewarn_afresh.mpd"
const LEFT_OUT := "won't be kept"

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


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	_store.lines_left_out.connect(func(words: String) -> void:
		_left.append([words, Engine.get_process_frames(), bool(_main.get("_edit_coming"))]))
	var text: String = FileAccess.get_file_as_string(FILE)
	if _check("%s read (%d lines, CRLF)" % [FILE, text.split("\n").size()], text.contains("\r\n")):
		await _patched(text)
		await _afresh(text, "afresh.mpd")
		await _afresh(FileAccess.get_file_as_string(LAID_OUT), "afresh_laid_out.mpd")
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
	await _frames(30)
	await create_timer(1.5).timeout
	await _frames(10)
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
	await _frames(30)
	await create_timer(1.5).timeout
	await _frames(10)
	var saved: String = _store.saved_text()
	_keep(kept, saved)
	var whole: String = str(_store.get("last_whole"))
	print("    the file against what Save writes: %s" % _trip_words(_trip(text, saved)))
	var gone := PackedStringArray()
	for line: String in _not_in(text, saved):
		var part: bool = line.strip_edges().left(2) in ["1 ", "2 ", "3 ", "4 ", "5 "]
		var blank: bool = line.strip_edges().is_empty()
		print("      not in it: %s%s" % [line, " (a part's line)" if part else " (a blank line)" if blank else ""])
		if not part and not blank:
			gone.append(line)
	var said: int = _said_count()
	_check("%s made unique (%s): what Save writes is written afresh (%s)" % [second, made, whole],
		not made.is_empty() and not whole.is_empty())
	_check("...the bar said %d of the file's lines won't be kept%s; what Save writes has not got %d of them"
		% [said, _said_left(), gone.size()], said == gone.size() and said > 0)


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


## The lines of [param was] that [param now] has not got in the same
## sub-model ("0 FILE ..."), each as often as it is missing, line ends and
## the spaces between words set aside.
static func _not_in(was: String, now: String) -> PackedStringArray:
	var have: Dictionary = {}
	var section: String = ""
	for line: String in now.replace("\r\n", "\n").split("\n"):
		var said: String = " ".join(line.replace("\t", " ").split(" ", false))
		if said.begins_with("0 FILE "):
			section = said.to_lower()
		var key: String = section + "|" + said
		have[key] = int(have.get(key, 0)) + 1
	var out := PackedStringArray()
	section = ""
	for line: String in was.replace("\r\n", "\n").trim_suffix("\n").split("\n"):
		var said: String = " ".join(line.replace("\t", " ").split(" ", false))
		if said.begins_with("0 FILE "):
			section = said.to_lower()
		var key: String = section + "|" + said
		if int(have.get(key, 0)) > 0:
			have[key] = int(have[key]) - 1
		else:
			out.append(line)
	return out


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


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
