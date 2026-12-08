## editrev5: an independent review's attacks on documents step 4 (docedit6: a
## second live document behind a flag, DocumentManager.tabs_on). The failure
## that matters is silent: an edit, a save, an autosave, an undo or an answer
## landing in the other document, or a part lost from either. Every case
## checks both documents' parts by hash (part, colour, place) before and after.
##
##   godot --headless --path . --script src/dev/editrev5_probe.gd -- [--er5-cases=a,b] [--er5-flag=off]
##
##   hand      a part lifted into the hand in A, the tab switched: back in A
##             where it stood, B as it was.
##   undo      Undo and Redo across switches: each model's own history.
##   dup       Ctrl+D in B right after a switch from A: B gets the copy.
##   subasm    a sub-assembly entered in A, the tab switched and back: A as it
##             was, nothing entered, an edit then A's alone.
##   tray      Simple's tray holding a part as the tab switches: nothing of it
##             in A, at most the one part in B.
##   bigopen   a big model opened in a tab of its own and the tab switched
##             while it is still being laid: every part of it lands in it.
##   autosave  a big model's autosave being made as the tab switches: its own
##             journal holds it, the tab's autosave the first model's.
##   save      a big model's Save writing as the tab switches: its own file
##             holds it, the other's file and dirty mark untouched.
##   setaside  an open in place sets the first model aside for Undo; an open in
##             a tab of its own then: Undo in the first still brings it back.
##   question  Start a new model? asked of the first model, a model opened
##             beside it while the question is up: the answer is the first's.
##   quit      an edit in the first model, the tab switched, the app closed
##             at once; started again (a run of its own on the same data
##             folder): the first model with that edit, and the other's work
##             somewhere the person can reach.
## --er5-flag=off runs the cases that apply with document tabs off.
extends SceneTree

const MODELS := "user://models/"
const UNSHOWN := "99999zzz.dat"
const F_TEXT := """0 ER5 First
0 Name: er5_first.ldr
0 Author: editrev5
1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 1 80 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 14 -80 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 2 0 -48 0 1 0 0 0 1 0 0 0 1 3003.dat
1 4 0 -24 -200 1 0 0 0 1 0 0 0 1 99999zzz.dat
"""
const A_TEXT := """0 ER5 Alpha
0 Name: er5_alpha.ldr
0 Author: editrev5
1 25 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 25 80 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 72 0 -48 0 1 0 0 0 1 0 0 0 1 3003.dat
1 72 160 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
"""
const C_TEXT := """0 FILE er5_wings.mpd
0 ER5 Wings
0 Name: er5_wings.mpd
0 Author: editrev5
1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 7 0 0 200 1 0 0 0 1 0 0 0 1 er5_wing.ldr
1 7 200 0 200 1 0 0 0 1 0 0 0 1 er5_wing.ldr
0 NOFILE
0 FILE er5_wing.ldr
0 ER5 Wing
0 Name: er5_wing.ldr
1 16 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 16 0 -48 0 1 0 0 0 1 0 0 0 1 3003.dat
0 NOFILE
"""
const X_TEXT := """0 ER5 Other
0 Name: er5_other.ldr
0 Author: editrev5
1 10 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 10 0 -48 0 1 0 0 0 1 0 0 0 1 3001.dat
"""
const EXPECT := "user://er5_expect.json"

var _failures: int = 0
var _main: Node
var _bar: ModelBar
var _docs: DocumentManager
var _verbs: EditVerbs
var _first: ModelDocument
var _a: ModelDocument
var _socket: Variant
var _rpc_id: int = 0
var _tabs: bool = true
var _cases: PackedStringArray = PackedStringArray(["hand", "undo", "dup", "subasm", "tray", "bigopen",
	"autosave", "save", "setaside", "question", "mcpids", "quit"])
var _findings: PackedStringArray = PackedStringArray()
## Every switch's time as Main measured it (last_switch_ms), ms, in order.
var _switches: Array = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	var after_restart: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--er5-cases="):
			_cases = arg.trim_prefix("--er5-cases=").split(",", false)
		elif arg == "--er5-flag=off":
			_tabs = false
		elif arg == "--er5-after-restart":
			after_restart = true
	DocumentManager.off = not _tabs
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_bar = _main.get("_bar")
	_docs = _main.get("_docs")
	_verbs = _main.get("_verbs")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	if after_restart:
		await _after_restart()
		await _end()
		return
	# Main's start keeps the window's tabs for the next from here on
	# (restore_tabs, tabs.json); a probe's start does not, so as doctabs_probe
	# does, this one calls it (docedit8).
	_main.call("restore_tabs")
	(_main.get("_store") as ModelStore).keeps = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	for pair: Array in [["er5_first.ldr", F_TEXT], ["er5_alpha.ldr", A_TEXT], ["er5_wings.mpd", C_TEXT],
			["er5_other.ldr", X_TEXT]]:
		_write(MODELS + str(pair[0]), str(pair[1]))
	_check("document tabs %s for this run" % ("on" if _tabs else "off"), DocumentManager.tabs_on() == _tabs)
	# The first model: opened over the untouched car, in place (the window's
	# first document, whose work is the tab's autosave).
	_first = await _open(MODELS + "er5_first.ldr")
	_check("the first model opened in the window's first document (%d documents, %d parts)"
		% [_docs.docs.size(), _ids(_first).size()], _first != null and _docs.docs.size() == 1
		and _ids(_first).size() == 4)
	if _tabs:
		_a = await _open(MODELS + "er5_alpha.ldr")
		_check("Alpha opened in a tab of its own (%d documents)" % _docs.docs.size(),
			_a != null and _a != _first and _docs.docs.size() == 2 and _ids(_a).size() == 4)
		print("  the window's first switch (Alpha's open): %.1f ms, moved %s" % [float(_main.get("last_switch_ms")),
			str(_main.get("last_switch_moved"))])
	for case: String in _cases:
		print("\n== %s" % case)
		var wrong: int = ModelDocument.wrong_document
		match case:
			"hand":
				await _case_hand()
			"undo":
				await _case_undo()
			"dup":
				await _case_dup()
			"subasm":
				await _case_subasm()
			"tray":
				await _case_tray()
			"bigopen":
				await _case_bigopen()
			"autosave":
				await _case_autosave()
			"save":
				await _case_save()
			"setaside":
				await _case_setaside()
			"question":
				await _case_question()
			"mcpids":
				await _case_mcpids()
			"speed":
				await _case_speed()
			"quit":
				await _case_quit()
				await _end()
				return
			_:
				_check("a case called %s" % case, false)
		if ModelDocument.wrong_document != wrong:
			print("  (tripwire: %d wrong-document writes refused in this case: %s)"
				% [ModelDocument.wrong_document - wrong, ModelDocument.last_wrong.left(220)])
	_end()


func _end() -> void:
	print("")
	print("TRIPS wrong %d, tripped %d, refused %d" % [ModelDocument.wrong_document, ModelDocument.tripped,
		ModelDocument.refused_stale])
	for line: String in _findings:
		print("FINDING " + line)
	if not _switches.is_empty():
		print("SWITCHES in order, ms: %s" % str(_switches))
	print("editrev5: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- helpers ---------------------------------------------------------------


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


static func _sha(text: String) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(text.to_utf8_buffer())
	return hashing.finish().hex_encode().left(16)


## Every part of [param doc]'s model (not its floor's): part, colour, place
## and turn from its lowest part, sorted, hashed.
static func _sig(doc: ModelDocument) -> String:
	return _sha("\n".join(_sig_lines(doc)))


static func _sig_lines(doc: ModelDocument) -> PackedStringArray:
	var lowest: float = INF
	for brick: BrickWorld.Brick in doc.world.bricks():
		if not doc.store.scenery.has(brick.id):
			lowest = minf(lowest, brick.transform.origin.y)
	var lines := PackedStringArray()
	for brick: BrickWorld.Brick in doc.world.bricks():
		if doc.store.scenery.has(brick.id):
			continue
		var o: Vector3 = (brick.transform.origin - Vector3(0.0, lowest, 0.0)).snapped(Vector3.ONE * 0.01)
		var b: Basis = brick.transform.basis
		lines.append("%s|%d|%s|%s|%s|%s" % [brick.part_id, brick.color_code, o, b.x.snapped(Vector3.ONE * 0.001),
			b.y.snapped(Vector3.ONE * 0.001), b.z.snapped(Vector3.ONE * 0.001)])
	lines.sort()
	return lines


static func _ids(doc: ModelDocument) -> Array:
	var out: Array = []
	if doc == null:
		return out
	for brick: BrickWorld.Brick in doc.world.bricks():
		if not doc.store.scenery.has(brick.id):
			out.append(brick.id)
	out.sort()
	return out


## Part lines in [param text]'s main model and its sub-files alike.
static func _part_lines(text: String) -> int:
	var count: int = 0
	for line: String in text.split("\n"):
		if line.strip_edges().begins_with("1 "):
			count += 1
	return count


func _settled(store: ModelStore = null) -> void:
	for _n: int in 6000:
		var watched: ModelStore = store if store != null else _main.get("_store")
		if not watched.laying and watched.awaited.is_empty():
			break
		await process_frame
	await _frames(6)


## [param path] opened as File › Open opens one (ModelBar._on_pick). The
## document shown after.
func _open(path: String) -> ModelDocument:
	var by: Builder.Intent = Builder.carry()
	if not await _bar.ask_to_replace("“%s”" % path.get_file(), by):
		return null
	var landed: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(path))
	var placed: int = landed if landed is int else -1
	if placed >= 0:
		_bar.opened.emit(placed)
	await _settled()
	return _docs.active().doc


## [param doc]'s tab pressed, as a person presses it.
func _show(doc: ModelDocument) -> void:
	if _docs.active().doc == doc:
		return
	_bar.tabs.pick(_docs.views.find(_docs.view_of(doc)))
	_switches.append(snappedf(float(_main.get("last_switch_ms")), 0.1))
	await _frames(3)


func _shown() -> ModelDocument:
	return _docs.active().doc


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
	return text


func _put(doc: ModelDocument, part: String, color: int, at: Vector3) -> int:
	return Builder.by(Builder.carry(), func() -> int:
		return doc.builder.put_part(part, color, Transform3D(Basis.IDENTITY, at)))


func _finding(words: String) -> void:
	_findings.append(words)


# -- cases -------------------------------------------------------------------


## A part lifted into the hand (Move, the M key) in A; the tab switched.
func _case_hand() -> void:
	await _show(_a)
	var a_was: String = _sig(_a)
	var f_was: String = _sig(_first)
	var f_held: String = _first.builder.held_part
	_a.builder.select_bricks([_ids(_a)[0]])
	_verbs.press("move")
	await _frames(3)
	var lifted: bool = _a.builder.holds_lifted_part() or _a.builder.is_carrying()
	await _show(_first)
	await _frames(4)
	_check("a part lifted in Alpha (%s), the tab switched: Alpha exactly as it was (%s = %s), First too"
		% [lifted, _sig(_a), a_was], _sig(_a) == a_was and _sig(_first) == f_was)
	print("  in hand: Alpha carrying %s lifted %s held '%s'; First carrying %s held '%s' (before '%s')" % [
		_a.builder.is_carrying(), _a.builder.holds_lifted_part(), _a.builder.held_part, _first.builder.is_carrying(),
		_first.builder.held_part, f_held])
	_check("...and nothing lifted in either", not _a.builder.holds_lifted_part() and not _first.builder.holds_lifted_part())
	# docedit8 (F7, by its print until now): Alpha's hand let go, and First
	# handed nothing of the part lifted in Alpha.
	_check("...Alpha's hand let go (carrying %s) and First handed nothing of the lift (held '%s', before '%s')"
		% [_a.builder.is_carrying(), _first.builder.held_part, f_held], not _a.builder.is_carrying()
		and not _first.builder.is_carrying() and _first.builder.held_part == f_held)
	await _show(_a)
	_a.builder.cancel_carry()
	await _frames(2)
	_check("...back on Alpha, the hand put away: Alpha exactly as it was", _sig(_a) == a_was and _sig(_first) == f_was)


## Undo and Redo across switches.
func _case_undo() -> void:
	await _show(_a)
	var a0: String = _sig(_a)
	var f0: String = _sig(_first)
	_put(_a, "3005", 4, Vector3(-400.0, -24.0, 0.0))
	var a1: String = _sig(_a)
	_put(_a, "3005", 1, Vector3(-480.0, -24.0, 0.0))
	var a2: String = _sig(_a)
	await _verbs.press("undo")
	await _frames(3)
	_check("two parts put in Alpha, one undone (%s = %s)" % [_sig(_a), a1], _sig(_a) == a1)
	await _show(_first)
	_first.builder.select_bricks([_ids(_first)[0]])
	_first.builder.paint_selection(10)
	var f1: String = _sig(_first)
	await _verbs.press("undo")
	await _frames(3)
	_check("in First a paint undone by Ctrl+Z: First back (%s = %s), Alpha as it was (%s = %s)"
		% [_sig(_first), f0, _sig(_a), a1], _sig(_first) == f0 and _sig(_a) == a1)
	await _verbs.press("redo")
	await _frames(3)
	_check("Redo in First: the paint again (%s = %s), Alpha as it was" % [_sig(_first), f1],
		_sig(_first) == f1 and _sig(_a) == a1)
	await _show(_a)
	await _verbs.press("redo")
	await _frames(3)
	_check("back on Alpha, Redo: Alpha's undone part again (%s = %s), First as it was" % [_sig(_a), a2],
		_sig(_a) == a2 and _sig(_first) == f1)
	await _verbs.press("undo")
	await _verbs.press("undo")
	await _frames(3)
	_check("Undo twice in Alpha: Alpha as it opened (%s = %s), First as it was" % [_sig(_a), a0],
		_sig(_a) == a0 and _sig(_first) == f1)
	await _show(_first)
	await _verbs.press("undo")
	await _frames(3)
	_check("Undo in First: its paint off, back as it opened (%s = %s)" % [_sig(_first), f0], _sig(_first) == f0)


## Ctrl+D right after a switch.
func _case_dup() -> void:
	await _show(_first)
	_first.builder.select_bricks([_ids(_first)[1]])
	await _show(_a)
	var a_count: int = _ids(_a).size()
	var f_was: String = _sig(_first)
	_a.builder.select_bricks([_ids(_a)[0]])
	await _verbs.press("duplicate")
	await _frames(4)
	_check("Ctrl+D in Alpha after a switch: Alpha one more (%d -> %d), First exactly as it was"
		% [a_count, _ids(_a).size()], _ids(_a).size() == a_count + 1 and _sig(_first) == f_was)
	await _verbs.press("undo")
	await _frames(3)
	_check("...and undone in Alpha", _ids(_a).size() == a_count)


## A sub-assembly entered in a third model; the tab switched and back.
func _case_subasm() -> void:
	var c: ModelDocument = await _open(MODELS + "er5_wings.mpd")
	if c == null or c == _a or c == _first:
		_check("the model with sub-assemblies opened in a tab of its own", false)
		return
	var shell: Shell = _main.get("_shell")
	var path: String = ""
	for brick: BrickWorld.Brick in c.world.bricks():
		if not Assemblies.path_of(brick).is_empty():
			path = Assemblies.path_of(brick)
			break
	shell.assemblies.enter(path)
	await _frames(3)
	var entered: String = shell.assemblies.entered
	var c_was: String = _sig(c)
	var a_was: String = _sig(_a)
	await _show(_a)
	_check("a sub-assembly entered in Wings (%s), Alpha's tab pressed: nothing entered over Alpha (%s)"
		% [entered, shell.assemblies.entered], shell.assemblies.entered.is_empty())
	_a.builder.select_bricks([_ids(_a)[1]])
	_a.builder.paint_selection(2)
	var a_now: String = _sig(_a)
	await _show(c)
	_check("Wings exactly as it was (%s = %s), Alpha's paint Alpha's (%s != %s)" % [_sig(c), c_was, a_now,
		a_was], _sig(c) == c_was and a_now != a_was)
	c.builder.select_bricks([_ids(c)[0]])
	c.builder.paint_selection(14)
	_check("a paint in Wings: Alpha untouched", _sig(_a) == a_now and _sig(c) != c_was)


## Simple's tray holding a part as the tab switches.
func _case_tray() -> void:
	await _show(_a)
	if not bool(_main.call("use_controls", &"simple")):
		_check("Simple comes up", false)
		return
	await _frames(10)
	var simple: Node = _main.get("_simple")
	var camera: Camera3D = _main.get("_camera")
	var a_was: String = _sig(_a)
	var f_was: String = _sig(_first)
	var f_count: int = _ids(_first).size()
	simple.call("_take", "3004")
	await _frames(2)
	await _show(_first)
	await _frames(6)
	var aim: Vector2 = camera.unproject_position(Vector3(-400.0, 0.0, -400.0))
	var lift: float = float(simple.call("p", float(simple.get("lift_points"))))
	simple.call("_drop_from_tray", aim, aim + Vector2(0.0, lift))
	await _frames(6)
	_check("a part taken from Simple's tray in Alpha, the tab switched, then dropped: Alpha exactly as it was, "
		+ "First %d -> %d" % [f_count, _ids(_first).size()], _sig(_a) == a_was
		and _ids(_first).size() - f_count <= 1 and (_ids(_first).size() == f_count) == (_sig(_first) == f_was))
	_main.call("use_controls", &"full")
	await _frames(6)
	if _ids(_first).size() > f_count:
		await _verbs.press("undo")
		await _frames(3)


## A big model opened beside, the tab switched while it is being laid.
func _case_bigopen() -> void:
	var text: String = FileAccess.get_file_as_string("res://models/castle.ldr")
	_write(MODELS + "er5_castle.ldr", text)
	await _show(_a)
	var a_was: String = _sig(_a)
	var f_was: String = _sig(_first)
	var by: Builder.Intent = Builder.carry()
	var done: Array = [false, -1]
	var opening := func() -> void:
		if not await _bar.ask_to_replace("“er5_castle”", by):
			done[0] = true
			return
		var landed: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(MODELS + "er5_castle.ldr"))
		done[1] = landed if landed is int else -1
		if int(done[1]) >= 0:
			_bar.opened.emit(int(done[1]))
		done[0] = true
	opening.call()
	await _frames(2)
	var big: ModelDocument = _shown()
	var laying: bool = big.store.laying
	var seen: int = _ids(big).size()
	await _show(_a)
	for _n: int in 6000:
		if done[0] and not big.store.laying:
			break
		await process_frame
	await _frames(10)
	# The same file opened with no switch, for the count.
	var again: ModelDocument = await _open(MODELS + "er5_castle.ldr")
	var whole: int = _ids(again).size() if again != null and again != big else -1
	print("  castle: %d parts when the tab was switched (laying %s), %d once its open ended (placed %d), %d opened whole"
		% [seen, laying, _ids(big).size(), int(done[1]), whole])
	_check("the castle opened beside and the tab switched as it was laid: every part in it (%d of %d)"
		% [_ids(big).size(), whole], whole > 0 and _ids(big).size() == whole and _sig(big) == _sig(again))
	_check("...Alpha and First exactly as they were", _sig(_a) == a_was and _sig(_first) == f_was)
	_check("...and the castle's own floor laid as an open lays it (scenery %d, whole open's %d)"
		% [big.store.scenery.size(), again.store.scenery.size() if again != null else -1],
		again != null and big.store.scenery.size() == again.store.scenery.size())


func _big() -> ModelDocument:
	for doc: ModelDocument in _docs.docs:
		if doc.store.title.to_lower().contains("castle") and _ids(doc).size() > 300:
			return doc
	return null


## A big model's autosave being made as the tab switches.
func _case_autosave() -> void:
	var big: ModelDocument = _big()
	if big == null:
		_check("a castle open (run bigopen first)", false)
		return
	await _show(big)
	await _frames(10)
	big.builder.select_bricks([_ids(big)[5]])
	big.builder.paint_selection(22)
	var big_sig: String = _sig(big)
	var f_sig: String = _sig(_first)
	var began: bool = false
	for _n: int in 3000:
		if bool(big.store.get("_autosaving")):
			began = true
			break
		await process_frame
	await _show(_first)
	var until: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < until and (bool(big.store.get("_autosaving")) or bool(big.store.get("_pending"))):
		await process_frame
	await _frames(10)
	var journal: String = FileAccess.get_file_as_string(big.store.own_autosave())
	var lines: int = _part_lines(journal)
	_check("the castle's autosave being made (%s) as the tab switched: its journal holds it (%d part lines, %d parts, colour 22 %s)"
		% [began, lines, _ids(big).size(), journal.contains("\n1 22 ")],
		began and not big.store.own_autosave() == ModelStore.autosave() and lines >= _ids(big).size()
		and journal.contains("\n1 22 "))
	var tab: String = FileAccess.get_file_as_string(ModelStore.autosave())
	_check("the tab's autosave is First's (%d part lines, no castle)" % _part_lines(tab),
		tab.contains("ER5 First") and _part_lines(tab) < 50)
	_check("...both as they were", _sig(big) == big_sig and _sig(_first) == f_sig)


## A big model's Save writing as the tab switches.
func _case_save() -> void:
	var big: ModelDocument = _big()
	if big == null:
		_check("a castle open (run bigopen first)", false)
		return
	await _show(_first)
	_first.builder.select_bricks([_ids(_first)[2]])
	_first.builder.paint_selection(5)
	var f_dirty: bool = _first.store.has_unsaved_work()
	var f_file: PackedByteArray = FileAccess.get_file_as_bytes(MODELS + "er5_first.ldr")
	await _show(big)
	big.builder.select_bricks([_ids(big)[7]])
	big.builder.paint_selection(26)
	var big_sig: String = _sig(big)
	var file: String = big.store.save_target(big.store.title)
	var before: PackedByteArray = FileAccess.get_file_as_bytes(file)
	var done: Array = [false, false]
	var saving := func() -> void:
		done[1] = await _bar._on_save()
		done[0] = true
	saving.call()
	await _frames(2)
	await _show(_first)
	for _n: int in 6000:
		if done[0]:
			break
		await process_frame
	await _frames(10)
	var written: String = FileAccess.get_file_as_string(file)
	print("  save answered %s; status: %s" % [done[1], _bar.status_text()])
	_check("the castle's Save writing as the tab switched: its file has its model (%d part lines, %d parts, colour 26 %s, changed %s)"
		% [_part_lines(written), _ids(big).size(), written.contains("\n1 26 "), written.to_utf8_buffer() != before],
		_part_lines(written) >= _ids(big).size() and written.contains("\n1 26 "))
	_check("...and the castle is clean after it (%s), First still dirty (%s -> %s) and its file untouched"
		% [not big.store.has_unsaved_work(), f_dirty, _first.store.has_unsaved_work()],
		not big.store.has_unsaved_work() and _first.store.has_unsaved_work() == f_dirty
		and FileAccess.get_file_as_bytes(MODELS + "er5_first.ldr") == f_file)
	if not written.contains("\n1 26 "):
		_finding("save: a tab pressed as the castle's Save began dropped the Save (nothing written), said: %s"
			% _bar.status_text())
	_check("...both models as they were", _sig(big) == big_sig)


## The first model set aside by an open in its place (a session's open_model
## with discard_changes, which opens in place); then the person opens another
## model, in a tab of its own with tabs on. Undo in the first brings it back.
func _case_setaside() -> void:
	await _show(_first)
	_put(_first, "3010", 15, Vector3(-600.0, -24.0, -600.0))
	var f_work: String = _sig(_first)
	var store: ModelStore = _first.store
	var said: String = await _say("open_model", {"name": "er5_other", "discard_changes": true})
	await _settled()
	var copy: String = str(store.opened_over.back()["path"]) if not store.opened_over.is_empty() else ""
	_check("a session's open over First's work, in place: First's work set aside for Undo (%s): %s"
		% [copy.get_file(), said.get_slice("\n", 0).left(80)], _shown() == _first
		and not copy.is_empty() and FileAccess.file_exists(copy))
	var other: ModelDocument = await _open(MODELS + "er5_alpha.ldr")
	_check("the person opens another model (%d documents)" % _docs.docs.size(), other != null)
	_check("First's set-aside copy still kept (%s)" % copy.get_file(), FileAccess.file_exists(copy))
	await _show(_first)
	# With tabs off the person's open went in First's place too: its Undo
	# first, then the session's.
	for _n: int in (1 if _tabs else 2):
		await _verbs.press("undo")
		await _settled()
	_check("Undo in First brings its work back (%s = %s, %d parts)" % [_sig(_first), f_work, _ids(_first).size()],
		_sig(_first) == f_work)
	if _sig(_first) != f_work:
		_finding("setaside: First's work set aside for Undo was deleted by an open in another document (ModelStore._forget_opens)")


## Start a new model? asked of First (its tab's ×, one tab), a model opened
## beside it while the question is up (an open the person did not make with
## the mouse: Studio start's, an address's): the answer is First's.
func _case_question() -> void:
	await _show(_first)
	_put(_first, "3009", 2, Vector3(600.0, -24.0, 600.0))
	var f_sig: String = _sig(_first)
	var f_count: int = _ids(_first).size()
	_bar.ask_for_new(false)
	await _frames(4)
	var asked: bool = _bar.get("_confirm_new") != null
	var landed: Array = [false]
	var opening := func() -> void:
		if await _bar.ask_to_replace("“er5_other”"):
			var placed: int = await _bar.open_with_progress(MODELS + "er5_other.ldr")
			if placed >= 0:
				_bar.opened.emit(placed)
		landed[0] = true
	opening.call()
	for _n: int in 600:
		if landed[0]:
			break
		await process_frame
	await _settled()
	var other: ModelDocument = _shown()
	var other_count: int = _ids(other).size()
	var dialog: BwDialog = _bar.get("_confirm_new")
	if dialog != null:
		dialog.extra_button().pressed.emit()
	await _frames(10)
	await _settled()
	print("  asked %s; the open landed in %s (%d parts); answered Start new without saving" % [asked,
		"First" if other == _first else "a tab of its own", other_count])
	_check("Start new without saving, asked of First: the model opened meanwhile kept (%d -> %d parts)"
		% [other_count, _ids(other).size()], other == _first or _ids(other).size() == other_count)
	_check("...and First as the answer says: new (%d -> %d parts) or, refused, as it was" % [f_count,
		_ids(_first).size()], _ids(_first).size() == 0 or _sig(_first) == f_sig)
	if other != _first and _ids(other).size() != other_count:
		_finding("question: Start new without saving asked of First emptied the model opened beside it meanwhile")


## A session's part numbers read in Alpha (as look_at_model gives them), the
## person on First by a press of its tab, the session's next edit_model by
## those numbers: First's parts of the same numbers are not Alpha's.
func _case_mcpids() -> void:
	if not _tabs:
		return
	await _show(_a)
	# The session reads Alpha's numbers as a session does, by a call
	# (docedit8: the probe took them from the world, no call made).
	var looked: String = await _say("look_at_model", {})
	var ids: Array = _ids(_a).slice(0, 2)
	var a_was: String = _sig(_a)
	await _show(_first)
	var f_was: String = _sig(_first)
	var mine: bool = _first.world.get_brick(int(ids[0])) != null
	var said: String = await _say("edit_model", {"recolor": [{"bricks": ids, "color": 0}]})
	await _settled()
	print("  ids %s read in Alpha (look_at_model: %s); First has a part numbered %d: %s; the session was told: %s"
		% [ids, looked.get_slice("\n", 0).left(60), int(ids[0]), mine, said.get_slice("\n", 0).left(160)])
	_check("a session's recolour by part numbers read in Alpha, sent after First's tab was pressed: First untouched (%s = %s)"
		% [_sig(_first), f_was], _sig(_first) == f_was)
	_check("...Alpha as it was", _sig(_a) == a_was)
	_check("...and the session told nothing was changed, and why", said.begins_with("Nothing was changed")
		and said.contains("changed tabs"))
	if _sig(_first) != f_was:
		_finding("mcpids: a session's edit_model by numbers it read in Alpha recoloured First's parts of those numbers after a tab press")
		await _verbs.press("undo")
		await _settled()
		return
	# Looked at again, the model shown is the session's: its edit is made there.
	await _say("look_at_model", {})
	var again: String = await _say("edit_model", {"recolor": [{"bricks": [_ids(_first)[0]], "color": 0}]})
	await _settled()
	_check("...looked at again, an edit by First's own numbers is made in First (%s)" % again.get_slice("\n", 0).left(60),
		_sig(_first) != f_was and _sig(_a) == a_was)
	await _verbs.press("undo")
	await _settled()
	_check("...and undone by the person's Undo", _sig(_first) == f_was)


## Switch time and memory (headless: the walk's own time, not a frame's).
func _case_speed() -> void:
	var times: Array[float] = []
	for n: int in 9:
		await _show(_a if n % 2 == 0 else _first)
		times.append(float(_main.get("last_switch_ms")))
	print("SWITCH small each: %s" % str(times))
	times.sort()
	print("SWITCH small median %.1f ms, worst %.1f ms (moved %s)" % [times[4], times[8],
		str(_main.get("last_switch_moved"))])
	var before: int = OS.get_static_memory_usage()
	var one: ModelDocument = await _open("res://models/orthanc.ldr")
	await _settled()
	var after_one: int = OS.get_static_memory_usage()
	await _show(_a)
	await _show(one)
	var first_show: float = float(_main.get("last_switch_ms"))
	var two: ModelDocument = await _open("res://models/orthanc.ldr")
	await _settled()
	var after_two: int = OS.get_static_memory_usage()
	await _show(one)
	var big_switch: float = float(_main.get("last_switch_ms"))
	print("SWITCH orthanc first show %.1f ms; orthanc to orthanc %.1f ms" % [first_show, big_switch])
	print("MEMORY static before %d MB, one Orthanc +%d MB, two +%d MB (%d and %d parts)" % [before >> 20,
		(after_one - before) >> 20, (after_two - before) >> 20, _ids(one).size(), _ids(two).size()])
	_check("small switch median within 100 ms (%.1f, headless)" % times[4], times[4] <= 100.0)
	_check("Orthanc's first show within 300 ms (%.1f, headless)" % first_show, first_show <= 300.0)


## An edit in First, the tab switched, the app closed at once; then started
## again by a run of its own on this data folder.
func _case_quit() -> void:
	if _a == null:
		_a = _first
	await _show(_first)
	_put(_first, "3008", 4, Vector3(-800.0, -24.0, 800.0))
	var f_sig: String = _sig(_first)
	var f_count: int = _ids(_first).size()
	await _show(_a)
	_put(_a, "3008", 1, Vector3(800.0, -24.0, -800.0))
	var a_sig: String = _sig(_a)
	# With tabs off "Alpha" is First: both edits are First's.
	if _a == _first:
		f_sig = a_sig
	var expect: Dictionary = {"f_sig": f_sig, "f_count": f_count, "f_title": _first.store.title,
		"a_sig": a_sig, "a_title": _a.store.title, "a_journal": _a.store.journal, "tabs": _tabs}
	_write(EXPECT, JSON.stringify(expect))
	await _frames(2)
	# The window closes (Main._exit_tree writes the working model first).
	_main.queue_free()
	await _frames(6)
	var tab: String = FileAccess.get_file_as_string(ModelStore.autosave())
	_check("the app closed half a second after First's edit and a switch: the tab's autosave has it (%d part lines, colour 4 3008 %s)"
		% [_part_lines(tab), tab.contains("3008.dat")], tab.contains("3008.dat"))
	if _tabs:
		var journal: String = FileAccess.get_file_as_string(str(expect["a_journal"]))
		_check("...Alpha's journal has Alpha's edit (%d part lines)" % _part_lines(journal),
			journal.contains("1 1 ") and journal.contains("3008.dat"))
	var data: String = OS.get_environment("XDG_DATA_HOME")
	if data.is_empty() or data.simplify_path() == OS.get_environment("HOME").path_join(".local/share").simplify_path():
		print("  (not started again: no data folder of this run's own)")
		return
	var output: Array = []
	var args: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script",
		"res://src/dev/editrev5_probe.gd", "--", "--er5-after-restart"]
	if not _tabs:
		args.append("--er5-flag=off")
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	for line: String in "\n".join(output).split("\n"):
		if line.begins_with("  ok") or line.begins_with("  FAIL") or line.begins_with("  restart") \
				or line.begins_with("FINDING"):
			print("  " + line)
	_check("started again on the same data folder: its checks passed (exit %d)" % code, code == 0)


func _after_restart() -> void:
	var expect: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EXPECT))
	# A probe's start restores nothing (Main skips it under --script): the
	# app's own start's restore, as Main runs it.
	var placed: int = await (_main.get("_store") as ModelStore).restore_fetched()
	if placed > 0:
		_bar.opened.emit(placed)
	await _settled()
	await _frames(30)
	# Then the window's other tabs, as Main's start brings them back since
	# docedit7 (tabs.json): each read from its journal when first shown, so
	# each tab pressed as a person would (docedit8).
	_main.call("restore_tabs")
	await _frames(4)
	for view: DocView in _docs.views.duplicate():
		if _docs.active() != view:
			_bar.tabs.pick(_docs.views.find(view))
		for _n: int in 600:
			if not view.doc.restoring and view.pending.is_empty():
				break
			await process_frame
		await _settled(view.doc.store)
	# The window's first document, Main's own: the tab's autosave's.
	var first: ModelDocument = _docs.docs[0]
	print("  restart: %d documents; shown %s, %d parts" % [_docs.docs.size(), first.store.title, _ids(first).size()])
	_check("restart: First back as it was closed, its last edit with it (%d parts, %s = %s)" % [_ids(first).size(),
		_sig(first), expect["f_sig"]], _sig(first) == str(expect["f_sig"]))
	if bool(expect.get("tabs", false)):
		var found: bool = false
		for doc: ModelDocument in _docs.docs:
			if _sig(doc) == str(expect["a_sig"]):
				found = true
		_check("restart: Alpha's unsaved work back in a tab (%d documents; its journal %s on disk)" % [
			_docs.docs.size(), "still" if FileAccess.file_exists(str(expect["a_journal"])) else "not"], found)
		if not found:
			_finding("restart: Alpha's unsaved work (in its own journal) is not brought back, nor offered")
