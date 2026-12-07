## docs: documents step 4 (docmodel.md, section 4). With document tabs on
## (DocumentManager.tabs_on), each open model is a document of its own, with
## its own world, builder, lattice and store, and the window shows one at a
## time. The failure this step must rule out is silent: an edit or a save
## landing in the other document.
##
##   godot --headless --path . --script src/dev/docs_probe.gd -- [--docs-cases=open,families,save,speed]
##
## In a window (by hand, under xvfb-run as tools/probe.sh runs one), with
## --pictures=DIR: the strip with the three tabs, B shown and then A, saved as
## DIR/tabs_<shown>_WxH.png.
##
##   open      A and B opened over the car through File › Open as a person
##             opens: each in a tab of its own, the car's and A's worlds as
##             they were; the window's model fields, the bar, the shell and
##             every panel hold the shown one; nothing outside a document's own
##             parts holds the hidden ones (DocRebind.holders); the strip's
##             tabs switch between them.
##   families  each change made in one document leaves the other exactly as it
##             was (every part, its place, its colour): a part put down as the
##             parts browser does, a paint, a move, a delete, a drop from
##             Simple's tray, a session's edit_model over MCP, a design run
##             landing in B over frames while the person paints in A, and
##             Build together's partner editing A while B is shown.
##   save      A and B saved, each by its own Save while shown, and opened
##             again in tabs of their own: each file's model is the document's
##             as it stood (every part, place and colour by hash), A's part the
##             app cannot show still in its file; each document's work in its
##             own journal, never the other's or the tab's.
##   wire      planted: a holder still holding A while B is shown puts a part
##             at the person's hand, and a call begun on A lands through B's
##             builder: each refused, nothing in either model, tripped as a
##             wrong-document write, and the person told in plain words.
##   speed     a switch on a small model, and Orthanc's first show, timed
##             (Main.last_switch_ms); two Orthancs open, the memory measured.
## Every case ends with the tripwire: no write landed in the wrong document
## (ModelDocument.wrong_document) and none outside an edit.
extends SceneTree

const MODELS := "user://models/"
## A: six parts and one the app cannot show (no such part in the library).
const A_TEXT := """0 Docs A
0 Name: docs_a.ldr
0 Author: docs_probe
1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 1 80 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 14 -80 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 2 0 -48 0 1 0 0 0 1 0 0 0 1 3003.dat
1 15 80 -48 0 1 0 0 0 1 0 0 0 1 3003.dat
1 0 0 -24 80 1 0 0 0 1 0 0 0 1 3004.dat
1 4 0 -24 -200 1 0 0 0 1 0 0 0 1 99999zzz.dat
"""
const B_TEXT := """0 Docs B
0 Name: docs_b.ldr
0 Author: docs_probe
1 25 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 25 0 -48 0 1 0 0 0 1 0 0 0 1 3001.dat
1 25 0 -72 0 1 0 0 0 1 0 0 0 1 3001.dat
1 72 160 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
1 72 -160 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
"""
const UNSHOWN := "99999zzz.dat"

var _failures: int = 0
var _main: Node
var _bar: ModelBar
var _docs: DocumentManager
var _a: ModelDocument
var _b: ModelDocument
var _car: ModelDocument
var _socket: Variant
var _rpc_id: int = 0
var _cases: PackedStringArray = PackedStringArray(["open", "families", "save", "wire", "speed"])
## Wrong-document writes the wire case makes on purpose, each refused.
var _planted: int = 0
## The worst switch timed on a small model, ms.
var _worst_switch: float = 0.0
## --pictures=DIR: in a window, the strip as it stands saved there.
var _pictures: String = ""


## The window as it stands, saved as DIR/tabs_[param called]_WxH.png, in a
## window with --pictures=DIR.
func _picture(called: String) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(30)
	await RenderingServer.frame_post_draw
	var size: Vector2i = root.size
	var shot: String = _pictures.path_join("tabs_%s_%dx%d.png" % [called, size.x, size.y])
	DirAccess.make_dir_recursive_absolute(_pictures)
	root.get_texture().get_image().save_png(shot)
	print("  picture: %s" % shot)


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
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--docs-cases="):
			_cases = arg.trim_prefix("--docs-cases=").split(",", false)
		elif arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DocumentManager.forced = true
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = true
	_bar = _main.get("_bar")
	_docs = _main.get("_docs")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	_car = _docs.active().doc
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	_write(MODELS + "docs_a.ldr", A_TEXT)
	_write(MODELS + "docs_b.ldr", B_TEXT)
	_check("document tabs are on for this run, and the window holds one document",
		DocumentManager.tabs_on() and _docs.docs.size() == 1)
	for case: String in _cases:
		print("\n== %s" % case)
		match case:
			"open":
				await _case_open()
			"families":
				await _case_families()
			"save":
				await _case_save()
			"speed":
				await _case_speed()
			"wire":
				await _case_wire()
			_:
				_check("a case called %s" % case, false)
	print("")
	# Quoted without the wire's marker, which probe.sh fails a run on: that is
	# for real ones, and these are planted.
	_check("no write landed in the wrong document (%d, %d of them planted): %s" % [ModelDocument.wrong_document,
		_planted, ModelDocument.last_wrong.trim_prefix("EDIT TRIPWIRE: ").left(200)],
		ModelDocument.wrong_document == _planted)
	_check("and none outside an edit (%d tripped, %d planted)" % [ModelDocument.tripped, _planted],
		ModelDocument.tripped == _planted)
	print("TRIPS wrong %d, tripped %d, refused %d, probe's own %d" % [ModelDocument.wrong_document,
		ModelDocument.tripped, ModelDocument.refused_stale, ModelDocument.probe_writes])
	print("docs: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- helpers ---------------------------------------------------------------


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


static func _sha(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish().hex_encode()


## Every part of [param doc]'s model but its floor's: part, colour and place,
## sorted and hashed. What "exactly as it was" is checked by.
static func _sig(doc: ModelDocument) -> String:
	return _sha("\n".join(_sig_lines(doc)).to_utf8_buffer()).left(16)


static func _sig_lines(doc: ModelDocument) -> PackedStringArray:
	# Heights from the model's lowest part: an open sets a model on its floor
	# (ModelStore's lift), so a model whose lowest part moved is reopened
	# higher or lower as a whole, the same model.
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
		lines.append("%s|%d|%s|%s|%s|%s" % [brick.part_id, brick.color_code, o,
			b.x.snapped(Vector3.ONE * 0.001), b.y.snapped(Vector3.ONE * 0.001), b.z.snapped(Vector3.ONE * 0.001)])
	lines.sort()
	return lines


## What differs between [param was] (lines) and [param now]'s parts, said.
static func _differs(was: PackedStringArray, now: ModelDocument) -> String:
	var lines: PackedStringArray = _sig_lines(now)
	var gone := PackedStringArray()
	var came := PackedStringArray()
	for line: String in was:
		if not lines.has(line):
			gone.append(line)
	for line: String in lines:
		if not was.has(line):
			came.append(line)
	return "gone %s; came %s" % [", ".join(gone), ", ".join(came)]


## [param doc]'s own parts (no floor's), by id.
static func _ids(doc: ModelDocument) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in doc.world.bricks():
		if not doc.store.scenery.has(brick.id):
			out.append(brick.id)
	out.sort()
	return out


func _settled() -> void:
	for _n: int in 3000:
		var store: ModelStore = _main.get("_store")
		if not store.laying and store.awaited.is_empty():
			break
		await process_frame
	await _frames(6)


## [param path] opened as File › Open opens a model (ModelBar._on_pick): the
## open carried from the press, asked over the model shown. Its document.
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


## [param doc]'s tab pressed on the strip, as a person presses it.
func _show(doc: ModelDocument) -> void:
	var at: int = _docs.views.find(_docs.view_of(doc))
	_bar.tabs.pick(at)
	await _frames(3)
	_worst_switch = maxf(_worst_switch, float(_main.get("last_switch_ms")))


## Whether the window, the bar, the shell and its panels hold [param doc]: what
## follows the model shown.
func _holds_shown(doc: ModelDocument) -> bool:
	var shell: Shell = _main.get("_shell")
	return _main.get("_world") == doc.world and _main.get("_builder") == doc.builder \
		and _main.get("_store") == doc.store and _bar.store == doc.store and _bar.world == doc.world \
		and shell.world == doc.world and shell.builder == doc.builder and shell.store == doc.store \
		and shell.assemblies.world == doc.world and DocumentManager.active_doc(_main) == doc \
		and ModelDocument.shown_doc() == doc


## Nothing outside [param doc]'s own parts and the actors working in it holds
## it while it is hidden (DocRebind.holders): checked and said.
func _nothing_holds(doc: ModelDocument, called: String) -> void:
	var held: PackedStringArray = DocRebind.holders(root, doc, _docs.docs)
	_check("nothing outside %s's own parts holds it while hidden (%d)%s" % [called, held.size(),
		(": " + ", ".join(held.slice(0, 12))) if not held.is_empty() else ""], held.is_empty())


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


## [param act] run in [param in_doc] (shown first), [param other] then checked
## exactly as it was, [param in_doc] changed.
func _family(called: String, in_doc: ModelDocument, other: ModelDocument, act: Callable) -> void:
	if _docs.active().doc != in_doc:
		await _show(in_doc)
	var other_was: String = _sig(other)
	var mine_was: String = _sig(in_doc)
	var wrong: int = ModelDocument.wrong_document
	var said: Variant = await act.call()
	await _settled()
	_check("%s in %s: it changed (%s -> %s), %s exactly as it was; %s" % [called, in_doc.store.title,
		mine_was, _sig(in_doc), other.store.title, str(said).get_slice("\n", 0).left(90)],
		_sig(in_doc) != mine_was and _sig(other) == other_was and ModelDocument.wrong_document == wrong)


# -- cases -------------------------------------------------------------------


func _case_open() -> void:
	# The model there first made somebody's work, as a person's part makes it:
	# an untouched Untitled one would be replaced in place.
	var first: Builder = _main.get("_builder")
	Builder.by(Builder.carry(), func() -> int:
		return first.put_part("3001", 4, Transform3D(Basis.IDENTITY, Vector3(-600.0, -24.0, -600.0))))
	_check("the model there first is somebody's work", not DocumentManager.untouched(_car))
	var car_was: String = _sig(_car)
	_a = await _open(MODELS + "docs_a.ldr")
	_check("A opened in a tab of its own beside the car (%d documents)" % _docs.docs.size(),
		_a != null and _a != _car and _docs.docs.size() == 2 and _a.world != _car.world
		and _a.store != _car.store and _a.builder != _car.builder)
	_check("A's six parts in its own world (%d), the car's as it was" % _ids(_a).size(),
		_ids(_a).size() == 6 and _sig(_car) == car_was)
	var a_was: String = _sig(_a)
	_b = await _open(MODELS + "docs_b.ldr")
	_check("B opened in a third tab (%d documents)" % _docs.docs.size(),
		_b != null and _b != _a and _docs.docs.size() == 3)
	_check("B's five parts in its own (%d), A's and the car's as they were" % _ids(_b).size(),
		_ids(_b).size() == 5 and _sig(_a) == a_was and _sig(_car) == car_was)
	_check("the window, the bar, the shell and its panels hold B, shown", _holds_shown(_b))
	_check("A's and the car's worlds hidden, B's shown",
		not _a.world.visible and not _car.world.visible and _b.world.visible)
	_check("each world numbered apart from the others (%d, %d, %d)" % [_car.world.generation(),
		_a.world.generation(), _b.world.generation()],
		_car.world.generation() != _a.world.generation() and _a.world.generation() != _b.world.generation())
	_nothing_holds(_a, "A")
	_nothing_holds(_car, "the car")
	var tabs: Dictionary = _bar.tabs.controls_by_name()
	_check("the strip has a tab for each (%s)" % ", ".join(PackedStringArray(tabs.keys())),
		tabs.has("doc_tab_0") and tabs.has("doc_tab_1") and tabs.has("doc_tab"))
	await _picture("b")
	await _show(_a)
	_check("A's tab pressed: the window holds A", _holds_shown(_a) and _a.world.visible and not _b.world.visible)
	await _picture("a")
	_nothing_holds(_b, "B")
	await _show(_b)
	_check("and B's again: B", _holds_shown(_b))
	_nothing_holds(_a, "A")


func _case_families() -> void:
	if _a == null:
		await _case_open()
	var on_floor := func(x: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY, Vector3(x, -24.0, 400.0))
	# A part put down as the parts browser puts one: the part in hand, a
	# click on the floor (Builder.put_part, as the bin's place does).
	await _family("a part from the parts browser", _b, _a, func() -> String:
		var builder: Builder = _main.get("_builder")
		builder.held_part = "3003"
		builder.held_color = 14
		var put: int = Builder.by(Builder.carry(), func() -> int:
			return builder.put_part("3003", 14, on_floor.call(240.0)))
		return "put %d" % put)
	await _family("a paint", _a, _b, func() -> String:
		var builder: Builder = _main.get("_builder")
		builder.select_bricks([_ids(_a)[0]])
		return "painted %d" % builder.paint_selection(10))
	await _family("a move", _a, _b, func() -> String:
		var builder: Builder = _main.get("_builder")
		builder.select_bricks([_ids(_a)[1]])
		return "moved %d" % builder.move_selection(Vector3i(0, 0, 20)))
	await _family("a delete", _a, _b, func() -> String:
		var builder: Builder = _main.get("_builder")
		builder.select_bricks([_ids(_a)[2]])
		return "removed %d" % builder.remove_selection())
	await _family("a drop from Simple's tray", _a, _b, func() -> String:
		if not bool(_main.call("use_controls", &"simple")):
			return "no Simple"
		await _frames(10)
		var simple: Node = _main.get("_simple")
		var camera: Camera3D = _main.get("_camera")
		var before: int = _a.world.brick_count()
		var aim: Vector2 = camera.unproject_position(Vector3(-400.0, 0.0, -400.0))
		var lift: float = float(simple.call("p", float(simple.get("lift_points"))))
		simple.call("_take", "3004")
		await _frames(2)
		simple.call("_drop_from_tray", aim, aim + Vector2(0.0, lift))
		await _frames(6)
		var laid: int = _a.world.brick_count() - before
		_main.call("use_controls", &"full")
		await _frames(6)
		return "tray laid %d" % laid)
	await _family("a session's edit_model over MCP", _b, _a, func() -> String:
		return await _say("edit_model", {"recolor": [{"bricks": _ids(_b).slice(0, 2), "color": 2}]}))
	await _switch_in_simple()
	await _design_while_editing()
	await _together_while_viewing()


## Tabs switched in Simple: what Simple set aside of each model's studio (its
## selection) goes back into that model, never the other.
func _switch_in_simple() -> void:
	await _show(_b)
	_b.builder.select_bricks([_ids(_b)[1]])
	var b_selected: Array = _b.builder.selection.keys()
	await _show(_a)
	_a.builder.select_bricks([_ids(_a)[0]])
	var a_selected: Array = _a.builder.selection.keys()
	var a_was: String = _sig(_a)
	var b_was: String = _sig(_b)
	if not bool(_main.call("use_controls", &"simple")):
		_check("Simple comes up", false)
		return
	await _frames(10)
	await _show(_b)
	_check("B's tab pressed in Simple: still Simple, over B",
		_main.get("_layer") == &"simple" and _holds_shown(_b))
	await _show(_a)
	_main.call("use_controls", &"full")
	await _frames(6)
	_check("back in the studio over A: A's selection its own (%s = %s)" % [_a.builder.selection.keys(),
		a_selected], _holds_shown(_a) and _a.builder.selection.keys() == a_selected)
	await _show(_b)
	_check("and B's its own (%s = %s)" % [_b.builder.selection.keys(), b_selected],
		_b.builder.selection.keys() == b_selected)
	_check("neither model changed by the round", _sig(_a) == a_was and _sig(_b) == b_was)
	_a.builder.clear_selection()
	_b.builder.clear_selection()


## A design run begun in B lands there over frames while the person, in A
## meanwhile, paints A's parts: B gets the design's change, A the person's.
func _design_while_editing() -> void:
	await _show(_b)
	var assistant: Assistant = _main.get("_assistant")
	_check("the idle assistant follows the model shown (B)", assistant.world == _b.world)
	var b_ids: Array = _ids(_b)
	var aims: Array = []
	for id: int in b_ids.slice(0, 3):
		aims.append(_b.world.get_brick(id).transform.origin.snapped(Vector3.ONE * 0.01))
	# The run as Send begins one (Assistant._start): its intent on B.
	assistant.set("_run", Builder.begin(""))
	assistant.set("_busy", true)
	_check("a run going holds B (Assistant.holds_document)", assistant.holds_document() == _b)
	# B's parts the run's own, as a design run's are when it changes what it
	# built: its design then takes down what it changes and lays it again
	# (Assistant._apply). Handed a model nobody built, _apply lays the whole
	# design over it, as editrev's design family does on pre261 (60 -> 119).
	assistant.set("_placed_ids", PackedInt64Array(b_ids))
	var edited: Assistant.Model = assistant.call("_edit", {"recolor": [{"bricks": b_ids.slice(0, 3),
		"color": 4}]})
	# Checked as a run checks its design before it lands it (editrev's design).
	var verdict: Dictionary = assistant.call("_check", edited, true) if edited != null else {"ok": false}
	_check("the run's design for B checked: %s" % str(verdict.get("summary", "")).left(80),
		bool(verdict.get("ok", false)))
	await _show(_a)
	_check("the person on A: the window holds A, the run still B",
		_holds_shown(_a) and assistant.world == _b.world)
	var b_was: String = _sig(_b)
	var a_was: String = _sig(_a)
	var done: Array = [false]
	FramePace.slice_us_for_probe = 1
	var landing := func() -> void:
		await assistant.call("_apply", edited, true, true, assistant.get("_run"))
		done[0] = true
	landing.call()
	var painted: int = 0
	var a_ids: Array = _ids(_a)
	for n: int in 240:
		if done[0]:
			break
		var builder: Builder = _main.get("_builder")
		builder.select_bricks([a_ids[n % a_ids.size()]])
		painted += builder.paint_selection([1, 4, 14][n % 3])
		await process_frame
	FramePace.slice_us_for_probe = 0
	assistant.set("_busy", false)
	# Red where the three stood: a part the design changes is taken down and
	# laid again, under a new number.
	var b_reds: int = 0
	for brick: BrickWorld.Brick in _b.world.bricks():
		if brick.color_code == 4 and aims.has(brick.transform.origin.snapped(Vector3.ONE * 0.01)):
			b_reds += 1
	_check("the design landed in B (%d of 3 parts red where they stood, landed %s, %d parts as before)"
		% [b_reds, done[0], _ids(_b).size()], done[0] and b_reds == 3 and _sig(_b) != b_was
		and _ids(_b).size() == b_ids.size())
	_check("the person's %d paints landed in A, none in B" % painted, painted > 0 and _sig(_a) != a_was)
	await _frames(4)
	_check("the run over, the assistant follows the model shown again (A)", assistant.world == _a.world)


## Build together's session on A, the person on B: a partner's part put down
## lands in A, nothing in B; the session goes on.
func _together_while_viewing() -> void:
	await _show(_a)
	var together: Together = _main.get("_together")
	if together == null:
		_check("Build together is made", false)
		return
	together.set_process(false)
	together.live = true
	together.set("_generation", _a.world.generation())
	together.set("_by", Builder.begin("together"))
	_check("a live session holds A (Together.holds_document)", together.holds_document() == _a)
	await _show(_b)
	_check("the person on B: the window holds B, the session still A",
		_holds_shown(_b) and together.world == _a.world)
	var a_was: String = _sig(_a)
	var b_was: String = _sig(_b)
	var a_count: int = _a.world.brick_count()
	var state: Array = ["3001", 2, Together.state_of(_a.world.get_brick(_ids(_a)[0]))[2], "", "", 0]
	# Four hundred LDU along x from A's first part (its origin's x, 10th number).
	(state[2] as Array)[9] = float((state[2] as Array)[9]) + 400.0
	together.call("_put", "docs-partner-1", state)
	await _frames(2)
	_check("a partner's part landed in A (%d -> %d parts), B exactly as it was" % [a_count,
		_a.world.brick_count()], _a.world.brick_count() == a_count + 1 and _sig(_a) != a_was and _sig(_b) == b_was)
	together.call("_put", "docs-partner-1", null)
	await _frames(2)
	_check("and taken off again in A", _a.world.brick_count() == a_count)
	together.live = false
	await _frames(4)
	_check("the session over, Build together follows the model shown again (B)", together.world == _b.world)


func _case_save() -> void:
	if _a == null:
		await _case_open()
	var tab_autosave: String = ModelStore.autosave()
	for pair: Array in [[_a, "docs_a.ldr", "docs_b.ldr"], [_b, "docs_b.ldr", "docs_a.ldr"]]:
		var doc: ModelDocument = pair[0]
		await _show(doc)
		var mine_before: PackedByteArray = FileAccess.get_file_as_bytes(MODELS + str(pair[1]))
		var other_file: PackedByteArray = FileAccess.get_file_as_bytes(MODELS + str(pair[2]))
		var saved: bool = await _bar._on_save()
		await _settled()
		var written: PackedByteArray = FileAccess.get_file_as_bytes(MODELS + str(pair[1]))
		_check("%s saved by its own Save while shown (%s), into its own file (%d -> %d bytes, changed %s)"
			% [pair[1], saved, mine_before.size(), written.size(), written != mine_before],
			saved and not written.is_empty() and written != mine_before)
		_check("%s untouched by it" % pair[2], FileAccess.get_file_as_bytes(MODELS + str(pair[2])) == other_file)
	_check("A's part the app cannot show still in its file",
		FileAccess.get_file_as_string(MODELS + "docs_a.ldr").contains(UNSHOWN))
	var a_sig: String = _sig(_a)
	var b_sig: String = _sig(_b)
	var a_lines: PackedStringArray = _sig_lines(_a)
	var b_lines: PackedStringArray = _sig_lines(_b)
	# Each document's work in its own journal (ModelStore.journal), never the
	# tab's: written once each has settled (ModelStore.AUTOSAVE_DELAY_MS).
	var until: int = Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < until and (_journal_parts(_a) != _ids(_a).size() + 1
			or _journal_parts(_b) != _ids(_b).size()):
		await process_frame
	_check("A's and B's work each in its own journal, the car's the tab's (%s, %s)"
		% [_a.store.journal.get_file(), _b.store.journal.get_file()],
		not _a.store.journal.is_empty() and not _b.store.journal.is_empty()
		and _a.store.journal != _b.store.journal and _car.store.journal.is_empty()
		and _a.store.own_autosave() != tab_autosave and _b.store.own_autosave() != tab_autosave)
	# A's journal holds its part the app cannot show too, where its file had it.
	_check("B's journal holds B's parts (%d of %d), A's A's and its unshown one (%d of %d + 1)"
		% [_journal_parts(_b), _ids(_b).size(), _journal_parts(_a), _ids(_a).size()],
		_journal_parts(_b) == _ids(_b).size() and _journal_parts(_a) == _ids(_a).size() + 1
		and FileAccess.get_file_as_string(_a.store.journal).contains(UNSHOWN))
	var tab_text: String = FileAccess.get_file_as_string(tab_autosave)
	_check("the tab's autosave is the car's work, nothing of A's or B's (%d part lines)"
		% tab_text.count("\n1 "), not tab_text.is_empty() and not tab_text.contains("Docs A")
		and not tab_text.contains("Docs B") and not tab_text.contains(UNSHOWN))
	# Opened again, each in a tab of its own.
	var a2: ModelDocument = await _open(MODELS + "docs_a.ldr")
	_check("A opened again (%d parts): the same model by hash (%s = %s)%s" % [_ids(a2).size(), _sig(a2), a_sig,
		"" if _sig(a2) == a_sig else ": " + _differs(a_lines, a2)], a2 != null and _sig(a2) == a_sig)
	var b2: ModelDocument = await _open(MODELS + "docs_b.ldr")
	_check("B opened again (%d parts): the same model by hash (%s = %s)%s" % [_ids(b2).size(), _sig(b2), b_sig,
		"" if _sig(b2) == b_sig else ": " + _differs(b_lines, b2)], b2 != null and _sig(b2) == b_sig)


## How many part lines [param doc]'s journal holds.
static func _journal_parts(doc: ModelDocument) -> int:
	var text: String = FileAccess.get_file_as_string(doc.store.journal)
	var count: int = 0
	for line: String in text.split("\n"):
		if line.strip_edges().begins_with("1 "):
			count += 1
	return count


func _case_wire() -> void:
	if _a == null:
		await _case_open()
	await _show(_b)
	ModelDocument.say_trips = false
	var a_was: String = _sig(_a)
	var b_was: String = _sig(_b)
	var wrong: int = ModelDocument.wrong_document
	# A panel the switch missed, still holding A's builder, at the person's hand.
	var put: Variant = _a.builder.put_part("3001", 1, Transform3D(Basis.IDENTITY, Vector3(800.0, -24.0, 0.0)))
	_planted += 1
	var said: String = _bar.status_text()
	_check("a part put into A, hidden, at the person's hand: refused (%s), A as it was, the person told: \"%s\""
		% [str(put), said], (put == null or int(put) == 0) and _sig(_a) == a_was
		and ModelDocument.wrong_document == wrong + 1 and said.contains("another tab"))
	# A call at work on A (its intent begun there) landing through B's builder.
	var by := Builder.Intent.new("docs-chat", _a.ticket())
	_a.store.title = "Docs A"
	by.ticket.title = "Docs A"
	var landed: Variant = Builder.by(by, func() -> int:
		return _b.builder.put_part("3001", 1, Transform3D(Basis.IDENTITY, Vector3(800.0, -24.0, 0.0))))
	_planted += 1
	said = _bar.status_text()
	_check("a call begun on A landing in B: refused (%s), B as it was, told: \"%s\"" % [str(landed), said],
		(landed == null or int(landed) == 0) and _sig(_b) == b_was and _sig(_a) == a_was
		and ModelDocument.wrong_document == wrong + 2 and said.contains("“Docs A”, open in another tab"))
	_check("each said as the wire says it: %s" % ModelDocument.last_wrong.trim_prefix("EDIT TRIPWIRE: ").left(160),
		ModelDocument.last_wrong.contains("wrong document") and ModelDocument.last_wrong.contains("docs_probe.gd"))
	ModelDocument.say_trips = true


func _case_speed() -> void:
	if _a == null:
		await _case_open()
	_worst_switch = 0.0
	var times: Array[float] = []
	for n: int in 9:
		await _show(_a if n % 2 == 0 else _b)
		times.append(float(_main.get("last_switch_ms")))
		print("  switch %d: %.1f ms, of it the walk %s ms" % [n, times[n],
			str((_main.get("last_switch_moved") as Dictionary).get("ms", "?"))])
	times.sort()
	var median: float = times[times.size() / 2]
	print("SWITCH small median %.1f ms, worst %.1f ms (moved %s)" % [median, _worst_switch,
		str(_main.get("last_switch_moved"))])
	# The median of nine: a box shared at three times its cores stretches any
	# one of them (heavy's load is in the log's head).
	_check("a switch between small models within 100 ms (median of 9 %.1f ms, worst %.1f)" % [median,
		_worst_switch], median <= 100.0)
	var before: int = OS.get_static_memory_usage()
	var one: ModelDocument = await _open("res://models/orthanc.ldr")
	await _settled()
	var after_one: int = OS.get_static_memory_usage()
	await _show(_a)
	await _show(one)
	var first_show: float = float(_main.get("last_switch_ms"))
	print("SWITCH orthanc first show %.1f ms" % first_show)
	_check("Orthanc's first show within 300 ms (%.1f ms)" % first_show, first_show <= 300.0)
	var two: ModelDocument = await _open("res://models/orthanc.ldr")
	await _settled()
	var after_two: int = OS.get_static_memory_usage()
	print("MEMORY static before %d MB, one Orthanc +%d MB, two +%d MB (%d and %d parts)" % [before >> 20,
		(after_one - before) >> 20, (after_two - before) >> 20, _ids(one).size(), _ids(two).size()])
	_check("two Orthancs open, each its own (%d, %d parts)" % [_ids(one).size(), _ids(two).size()],
		one != two and _ids(one).size() > 9000 and _ids(two).size() == _ids(one).size())
