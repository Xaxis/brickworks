## bindrev2: a second independent review's attacks on docbind2 (documents step
## 2 after bindrev's FIX FIRST: each written file its own FileBinding, only an
## open, a Save, a Save as or a rename sets the bound name, save_target the one
## step from a name to a file, one WriteGate comparing bytes). Run the same on
## docbind2 and on nextgen; it names nothing only docbind2 has, so each FAIL
## says whether nextgen does the same. "Another program" or "another window"
## is bytes written into the file as any of those writes them, its time set
## back to the second this window knew where that matters.
##   godot --headless --path . --script src/dev/bindrev2_probe.gd
##   BINDREV2_CASES=bigsame,apartundo,typedmcp,renameother,bomrestore,journalopen,unopened
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 3600.0
const CASES := ["bigsame", "apartundo", "typedmcp", "renameother", "bomrestore", "journalopen", "unopened",
	"reach", "oldread"]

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
		print("bindrev2 probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	print("TREE %s" % ["docbind2" if _branch else "nextgen"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	var cases: Array = Array(OS.get_environment("BINDREV2_CASES").split(",", false))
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
	print("\nbindrev2 probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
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


static func _time_to(path: String, second: int) -> void:
	var out: Array = []
	OS.execute("touch", ["-m", "-d", "@%d" % second, ProjectSettings.globalize_path(path)], out)


static func _with_line(bytes: PackedByteArray, line: String) -> PackedByteArray:
	var out: PackedByteArray = bytes.duplicate()
	out.append_array(line.to_utf8_buffer())
	return out


## A small model of [param title]: three 2x4 bricks in two steps.
static func _small(title: String, colour: int = 4) -> PackedByteArray:
	var lines := PackedStringArray(["0 " + title, "0 Name: " + title + ".ldr", "0 Author: bindrev2",
		"1 %d 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat" % colour, "1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"0 STEP", "1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP", ""])
	return "\n".join(lines).to_utf8_buffer()


## A model of [param title] bigger than FileBinding.ALWAYS_READ (128 KB):
## [param count] 1x1 plates on a grid, in one step.
static func _big(title: String, count: int) -> PackedByteArray:
	var lines := PackedStringArray(["0 " + title, "0 Name: " + title + ".ldr", "0 Author: bindrev2"])
	for n: int in count:
		lines.append("1 4 %d -8 %d 1 0 0 0 1 0 0 0 1 3024.dat" % [(n % 60) * 20, (n / 60) * 20])
	lines.append("0 STEP")
	lines.append("")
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


func _open(path: String) -> String:
	_main.call("clear_model")
	await _frames(4)
	var said: String = await _say("open_model", {"name": path.get_file().get_basename()})
	await _settled()
	if not said.begins_with("Opened"):
		print("  open %s: %s" % [path.get_file(), said.get_slice("\n", 0).left(160)])
	return said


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
	for _n: int in 6000:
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


func _offer_showing() -> bool:
	var offer: Variant = _main.get("_reload_offer")
	return offer != null and bool(offer.call("showing"))


func _poll() -> void:
	_main.set("_tabs_looked", 0)
	_main.call("_watch_other_tabs")
	await _frames(2)


static func _parts(bytes: PackedByteArray, part: String) -> int:
	return bytes.get_string_from_utf8().count(part)


func _forget_record() -> void:
	var own_file: String = TabSession.path(ModelStore.OWN_FILE)
	if FileAccess.file_exists(own_file):
		DirAccess.remove_absolute(own_file)


# -- cases ---------------------------------------------------------------------------


## Another program's same-size change to a model file over 128 KB, its time
## put back to the second this window read it (a sync tool, rsync -t, a copy
## that keeps times): the once-a-second look skips the read by design; the
## Save must still not write over it (the gate reads the bytes). nextgen
## judged it by the second and the size (twinrev F2).
func _case_bigsame() -> void:
	var path: String = MODELS + "Plaza.ldr"
	var base: PackedByteArray = _big("Plaza", 3300)
	print("  Plaza.ldr: %d bytes" % base.size())
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_clear_models()
	_put(path, base)
	var old: int = int(Time.get_unix_time_from_system()) - 300
	_time_to(path, old)
	await _open(path)
	print("  opened “%s”: %d parts, own %s" % [_store.title, _world.brick_count(), _own().get_file()])
	var theirs: PackedByteArray = _mutate(base, 1500)
	_put(path, theirs)
	_time_to(path, old)
	print("  another program: same size %s, same second %s" % [theirs.size() == base.size(),
		FileAccess.get_modified_time(path) == old])
	await _poll()
	print("  the look: offer showing %s" % _offer_showing())
	_dismiss()
	_paint(10)
	var said: Array = await _save()
	print("  Save: %s \"%s\"" % [said[0], str(said[1]).left(150)])
	_check("Save: another program's same-size, same-second change to a big file not written over",
		_bytes(path) == theirs)
	_dismiss()


## A session's file of its own name (save_model "Tower"), then a Clear that one
## undo puts back (clear_model's "undo puts it back"), then another program's
## change to Tower.ldr, then the session's save_model "Tower" again. bindrev F1
## was this for the file on the computer; this is its sibling in the person's
## models (gaterev G1's table, now ModelStore._apart).
func _case_apartundo() -> void:
	var castle: PackedByteArray = _small("Castle")
	await _fresh(castle, MODELS + "Castle.ldr")
	_paint()
	var tower: String = MODELS + "Tower.ldr"
	var said: String = await _say("save_model", {"name": "Tower.ldr"})
	print("  save_model Tower.ldr: %s" % said.get_slice("\n", 0).left(150))
	if not _check("the session wrote Tower.ldr", FileAccess.file_exists(tower)):
		return
	# Plain: another program's change, then the session's save again.
	var theirs: PackedByteArray = _with_line(_bytes(tower), "0 // changed in another program\n")
	_put(tower, theirs)
	_paint(1)
	said = await _say("save_model", {"name": "Tower.ldr"})
	print("  save_model Tower.ldr after another program's change: %s" % said.get_slice("\n", 0).left(170))
	_check("save_model: another program's change to the session's own file not written over",
		_bytes(tower) == theirs)
	# After a Clear that one undo puts back.
	_put(tower, _small("Tower"))
	await _fresh(castle, MODELS + "Castle.ldr")
	_paint()
	said = await _say("save_model", {"name": "Tower.ldr"})
	var ours: PackedByteArray = _bytes(tower)
	print("  save_model Tower.ldr: %s" % said.get_slice("\n", 0).left(120))
	_main.call("clear_model", true, "bindrev2 clear")
	await _frames(4)
	var undone: bool = _builder.undo()
	await _settled()
	print("  cleared and undone (%s): “%s”, %d parts, own %s" % [undone, _store.title,
		_world.brick_count(), _own().get_file()])
	var theirs2: PackedByteArray = _with_line(ours, "0 // changed in another program again\n")
	_put(tower, theirs2)
	_paint(2)
	said = await _say("save_model", {"name": "Tower.ldr"})
	print("  save_model Tower.ldr after Clear, Undo and another program's change: %s"
		% said.get_slice("\n", 0).left(170))
	_check("save_model after a Clear undone: another program's change to Tower.ldr not written over",
		_bytes(tower) == theirs2)
	_dismiss()


## A name typed in the field (a Save as to come), and a session's save_model
## meanwhile: of the typed name, then the person's Save of it; of the model's
## own file, which must keep its model's name.
func _case_typedmcp() -> void:
	var castle: PackedByteArray = _small("Castle")
	var path: String = await _fresh(castle, MODELS + "Castle.ldr")
	_paint()
	_name_as("Barn")
	await _frames(2)
	var said: String = await _say("save_model", {"name": "Barn.ldr"})
	print("  typed “Barn”; save_model Barn.ldr: %s" % said.get_slice("\n", 0).left(150))
	_paint(1)
	var saved: Array = await _save()
	print("  Save named “Barn”: %s \"%s\"; own %s; files %s" % [saved[0], str(saved[1]).left(150),
		_own().get_file(), DirAccess.get_files_at(MODELS)])
	_check("the person's Save of “Barn” after the session wrote Barn.ldr from this model: saved, not refused",
		bool(saved[0]))
	_check("…Barn.ldr holds the latest edit (the second paint)",
		_bytes(MODELS + "Barn.ldr").get_string_from_utf8().count("1 2 ") >= 2)
	_check("…and Castle.ldr is as it was", _bytes(path) == castle)
	_dismiss()
	# The model's own file, by a session, while "Barn" is typed.
	path = await _fresh(castle, MODELS + "Castle.ldr")
	_paint()
	_name_as("Barn")
	await _frames(2)
	said = await _say("save_model", {"name": "Castle.ldr"})
	var first: String = _bytes(path).get_string_from_utf8().get_slice("\n", 0)
	print("  typed “Barn”; save_model Castle.ldr: %s; Castle.ldr's first line \"%s\"" % [
		said.get_slice("\n", 0).left(150), first])
	print("  INFO (not counted): Castle.ldr written by a session while “Barn” was typed, its model called “%s”"
		% first.trim_prefix("0 ").strip_edges())
	_dismiss()


## The model's own file renamed in Open's list (this window), then another
## model saved elsewhere under the old name: Save writes the renamed file, and
## the new model of the old name is left as it is.
func _case_renameother() -> void:
	var castle: PackedByteArray = _small("Castle")
	var path: String = await _fresh(castle, MODELS + "Castle.ldr")
	_paint()
	var said: String = _store.rename_saved("Castle", "Keep")
	await _frames(4)
	print("  rename Castle -> Keep: \"%s\"; title “%s”, own %s; files %s" % [said, _store.title,
		_own().get_file(), DirAccess.get_files_at(MODELS)])
	var other: PackedByteArray = _small("Castle", 14)
	_put(path, other)
	await _poll()
	print("  another window saved a new “Castle”; offer showing %s" % _offer_showing())
	_dismiss()
	_paint(1)
	var saved: Array = await _save()
	print("  Save: %s \"%s\"; own %s; files %s" % [saved[0], str(saved[1]).left(150), _own().get_file(),
		DirAccess.get_files_at(MODELS)])
	_check("the new model saved as Castle.ldr elsewhere is left as it is", _bytes(path) == other)
	_check("…and the work is in Keep.ldr", bool(saved[0]) and _bytes(MODELS + "Keep.ldr").get_string_from_utf8()
		.count("1 2 ") >= 2)
	_dismiss()


## A model file that begins with a byte-order mark (MLCad, LDCad and Notepad on
## Windows write one), one part line the app cannot show: edited, autosaved
## (docbind2 puts its journal line first in the autosave), the window started
## again, then saved. Every part in place and in colour, the mark kept, no
## journal line in the person's file.
func _case_bomrestore() -> void:
	var bom := PackedByteArray([0xEF, 0xBB, 0xBF])
	var lines := PackedStringArray(["0 Castle", "0 Name: Castle.ldr", "0 Author: bindrev2",
		"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 15 0 -48 0 1 0 0 0 1 0 0 0 1 bindrev2_nosuch.dat", "0 STEP", ""])
	var castle: PackedByteArray = bom.duplicate()
	castle.append_array("\r\n".join(lines).to_utf8_buffer())
	var path: String = await _fresh(castle, MODELS + "Castle.ldr")
	print("  opened “%s” (BOM, CRLF, an unknown part): %d parts, own %s" % [_store.title,
		_world.brick_count(), _own().get_file()])
	_paint(1)
	_store.keeps = true
	var kept: String = _store.write_now()
	await _frames(10)
	_store.keeps = false
	var auto: PackedByteArray = _bytes(kept) if not kept.is_empty() else PackedByteArray()
	print("  autosaved %s: %d bytes, begins \"%s\"" % [kept.get_file(), auto.size(),
		auto.slice(0, mini(auto.size(), 60)).get_string_from_utf8().c_escape()])
	var back: int = _store.restore()
	await _settled()
	(_bar.get("_name") as LineEdit).text = _store.title
	print("  restored %d as “%s”, %d parts, own %s" % [back, _store.title, _world.brick_count(),
		_own().get_file()])
	_check("the restore brought the model back under its own name", _store.title == "Castle")
	_paint(2)
	var said: Array = await _save()
	var now: PackedByteArray = _bytes(path)
	var text: String = now.get_string_from_utf8()
	print("  Save: %s \"%s\"; %d bytes, begins %s" % [said[0], str(said[1]).left(120), now.size(),
		now.slice(0, 3).hex_encode()])
	_check("Save wrote Castle.ldr", bool(said[0]))
	_check("…its byte-order mark kept", now.size() > 3 and now[0] == 0xEF and now[1] == 0xBB and now[2] == 0xBF)
	_check("…no journal line in the person's file", not text.contains("!BRICKWORKS JOURNAL"))
	_check("…three 3001 and the unknown part: every part kept",
		text.count("3001.dat") == 3 and text.count("bindrev2_nosuch.dat") == 1)
	_check("…the model is still called Castle in its file", text.contains("0 Castle"))
	_forget_record()
	_dismiss()


## The work a start brings back that this build cannot show (none of its
## parts here: a part the library lacks, or on the web a fetch that failed) is
## kept as "Castle - could not open" in File › Open, "as it was", for a later
## build. The person then builds on the empty baseplate, still called
## “Castle”, and presses Save: where does it write? Never over the kept copy.
## With the person's saved Castle.ldr there, and with none (the work lived
## only in the autosave); parts the library lacks (the open fails: the model
## comes back Untitled), and a model whose parts are all in a sub-model nothing
## places (the open succeeds with none placed, "none of its N parts came back":
## the model comes back called Castle, sfreview F2's case).
func _case_unopened() -> void:
	var unknown: String = ("0 Castle\n0 Name: Castle.ldr\n0 Author: bindrev2\n"
		+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 bindrev2_nosuch.dat\n"
		+ "1 1 40 0 0 1 0 0 0 1 0 0 0 1 bindrev2_nosuch2.dat\n")
	var unplaced: String = ("0 FILE castle.ldr\n0 Castle\n0 Name: castle.ldr\n0 Author: bindrev2\n0 NOFILE\n"
		+ "0 FILE wing.ldr\n0 Wing\n0 Name: wing.ldr\n"
		+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 1 40 0 0 1 0 0 0 1 0 0 0 1 bindrev2_nosuch.dat\n0 NOFILE\n")
	# The part a 2x4 brick is laid as here, from a model opened as Open opens it.
	await _fresh(_small("Probe"), MODELS + "Probe.ldr")
	var brick_part: String = (_world.bricks()[0] as BrickWorld.Brick).part_id if _world.brick_count() > 0 \
		else "3001.dat"
	print("  a 2x4 brick is laid as \"%s\"" % brick_part)
	for with_file: bool in [true, false]:
		await _fetch_failed(with_file, brick_part)
	for setup: Array in [[unknown, true], [unknown, false]]:
		var work: String = setup[0]
		var with_file: bool = setup[1]
		_main.call("clear_model")
		await _frames(4)
		_dismiss()
		_clear_models()
		var castle: PackedByteArray = _small("Castle")
		if with_file:
			_put(MODELS + "Castle.ldr", castle)
		_forget_record()
		_world.clear()
		_builder.lattice.clear()
		_store.title = ModelStore.UNTITLED
		_put(ModelStore.autosave(), work.to_utf8_buffer())
		var back: int = await _store.restore_fetched()
		await _settled()
		(_bar.get("_name") as LineEdit).text = _store.title
		var kept_path: String = MODELS + "Castle - could not open.ldr"
		var kept: PackedByteArray = _bytes(kept_path)
		print("  [%s] restored %d; “%s”, %d parts, own %s; said \"%s\"; files %s" % [
			"Castle.ldr there" if with_file else "no Castle.ldr", back, _store.title,
			_world.brick_count(), _own().get_file(), _store.unrestored.left(120),
			DirAccess.get_files_at(MODELS)])
		if not _check("the work it could not show is kept as “Castle - could not open”",
				kept.get_string_from_utf8().contains("bindrev2_nosuch.dat")):
			continue
		# The person builds on the empty baseplate and saves.
		var at := Transform3D(Basis.IDENTITY, Vector3(200.0, 0.0, 200.0))
		var put: int = _builder.put_part(brick_part, 14, at)
		if put == 0:
			put = _world.add_brick(brick_part, 14, at)
		_store.touch()
		await _frames(4)
		var said: Array = await _save()
		print("  [%s] built %d, Save: %s \"%s\"; own %s; files %s" % [
			"Castle.ldr there" if with_file else "no Castle.ldr", put, said[0], str(said[1]).left(140),
			_own().get_file(), DirAccess.get_files_at(MODELS)])
		_check("[%s] Save leaves the kept copy of the work it could not open as it was" % [
			"Castle.ldr there" if with_file else "no Castle.ldr"], _bytes(kept_path) == kept)
		if with_file:
			_check("…and Castle.ldr is written only if the person was asked (here: untouched or asked)",
				_bytes(MODELS + "Castle.ldr") == castle or bool(said[0]))
		_dismiss()
		_forget_record()
		if FileAccess.file_exists(ModelStore.autosave()):
			DirAccess.remove_absolute(ModelStore.autosave())


## A start whose open of the work succeeded but laid nothing and awaits
## nothing (ModelStore._restored's "none of its N parts came back": on the web,
## every part in the catalogue whose fetch failed, as in an outage). The branch
## is driven as restore_fetched drives it: the work's text, the model named as
## the open named it, then _restored with that result. Then the person builds on
## the empty baseplate called “Castle” and presses Save.
func _fetch_failed(with_file: bool, brick_part: String) -> void:
	var tag: String = "fetches failed, %s" % ("Castle.ldr there" if with_file else "no Castle.ldr")
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_clear_models()
	_forget_record()
	var castle: PackedByteArray = _small("Castle")
	var work: String = _small("Castle", 2).get_string_from_utf8()
	if with_file:
		_put(MODELS + "Castle.ldr", castle)
	_world.clear()
	_builder.lattice.clear()
	await _frames(2)
	_store.title = "Castle"
	var back: int = int(_store.call("_restored", work, {"error": "", "placed": 0}))
	await _frames(4)
	(_bar.get("_name") as LineEdit).text = _store.title
	var kept_path: String = MODELS + "Castle - could not open.ldr"
	var kept: PackedByteArray = _bytes(kept_path)
	print("  [%s] back %d; “%s”, %d parts, own %s; said \"%s\"; files %s" % [tag, back, _store.title,
		_world.brick_count(), _own().get_file(), _store.unrestored.left(140), DirAccess.get_files_at(MODELS)])
	if not _check("[%s] the work is kept as “Castle - could not open”" % tag, not kept.is_empty()):
		return
	var at := Transform3D(Basis.IDENTITY, Vector3(200.0, 0.0, 200.0))
	var put: int = _builder.put_part(brick_part, 14, at)
	if put == 0:
		put = _world.add_brick(brick_part, 14, at)
	_store.touch()
	await _frames(4)
	var said: Array = await _save()
	print("  [%s] built %d (%d parts), Save named “%s”: %s \"%s\"; own %s; files %s" % [tag, put,
		_world.brick_count(), _store.title, said[0], str(said[1]).left(140), _own().get_file(),
		DirAccess.get_files_at(MODELS)])
	_check("[%s] Save leaves the kept copy (the only file of the work this build could not open) as it was"
		% tag, _bytes(kept_path) == kept)
	# Where the kept work can still be found: File › Versions of the kept copy.
	var versions: Array = ModelVersions.of("Castle - could not open")
	var found: bool = false
	for version: Variant in versions:
		if version is Object and int(version.get("parts")) == 3:
			found = true
	print("  [%s] versions of “Castle - could not open”: %d, one holds the kept work: %s; Castle.ldr holds the new part: %s"
		% [tag, versions.size(), found, _bytes(MODELS + "Castle.ldr").get_string_from_utf8().contains("1 14 ")])
	if with_file:
		_check("[%s] …and Castle.ldr is not written unasked" % tag,
			_bytes(MODELS + "Castle.ldr") == castle or not bool(said[0]) or str(said[1]).contains("Castle.ldr"))
	_dismiss()
	_forget_record()


## Castle.ldr as docbind2's Save after an undone open leaves it (the autosave's
## journal line first, then the model): opened by each build, then saved.
## Printed, not counted: what a build without the journal (nextgen, a rollback)
## and LDraw's own rule (the first line is the title) make of it.
func _case_oldread() -> void:
	var text: String = ("0 !BRICKWORKS JOURNAL {\"title\":\"Castle\",\"file\":\"Castle.ldr\",\"bound_as\":\"Castle\","
		+ "\"known_sha\":\"42817f72dd8399caab7b139c206cb9674b84ad3bcce32d2dc510e3fc5a2c6094\"}\n") \
		+ _small("Castle", 2).get_string_from_utf8()
	await _fresh(text.to_utf8_buffer(), MODELS + "Castle.ldr")
	(_bar.get("_name") as LineEdit).text = _store.title
	print("  OLDREAD opened: “%s”, %d parts, own %s" % [_store.title, _world.brick_count(), _own().get_file()])
	_paint()
	var said: Array = await _save()
	print("  OLDREAD Save: %s \"%s\"; files %s; Castle.ldr's first line \"%s\"" % [said[0], str(said[1]).left(120),
		DirAccess.get_files_at(MODELS), _bytes(MODELS + "Castle.ldr").get_string_from_utf8().get_slice("\n", 0).left(60)])
	_dismiss()


## Which works a start really brings back as "none of its N parts came back"
## (opened, nothing laid or awaited, parts counted): each tried through
## restore() as a start does, its outcome printed. Not counted.
func _case_reach() -> void:
	var tries: Dictionary = {
		"singular matrix": "0 Castle\n0 Name: Castle.ldr\n1 4 0 0 0 0 0 0 0 0 0 0 0 0 3001.dat\n",
		"sub-model of a singular copy": ("0 FILE castle.ldr\n0 Castle\n1 4 0 0 0 0 0 0 0 0 0 0 0 0 wing.ldr\n0 NOFILE\n"
			+ "0 FILE wing.ldr\n0 Wing\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n0 NOFILE\n"),
		"self-reference": "0 FILE castle.ldr\n0 Castle\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 castle.ldr\n0 NOFILE\n",
		"nan position": "0 Castle\n0 Name: Castle.ldr\n1 4 nan 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n",
		"huge position": "0 Castle\n0 Name: Castle.ldr\n1 4 1e30 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n",
		"empty sub-model copy": ("0 FILE castle.ldr\n0 Castle\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 wing.ldr\n0 NOFILE\n"
			+ "0 FILE wing.ldr\n0 Wing\n0 NOFILE\n"),
	}
	for label: String in tries:
		_main.call("clear_model")
		await _frames(4)
		_dismiss()
		_clear_models()
		_forget_record()
		_world.clear()
		_builder.lattice.clear()
		_store.title = ModelStore.UNTITLED
		_store.unrestored = ""
		_put(ModelStore.autosave(), (tries[label] as String).to_utf8_buffer())
		var back: int = _store.restore()
		await _settled()
		print("  REACH [%s] back %d, “%s”, %d parts, awaited %d, own %s, said \"%s\"" % [label, back, _store.title,
			_world.brick_count(), _store.awaited.size(), _own().get_file(), _store.unrestored.left(100)])
	_forget_record()


## The autosave kept aside by an open (Undo of an open puts it back) holds the
## journal line first: the work put back, then saved, must not carry it, and
## every part must be there.
func _case_journalopen() -> void:
	var castle: PackedByteArray = _small("Castle")
	var path: String = await _fresh(castle, MODELS + "Castle.ldr")
	_put(MODELS + "Other.ldr", _small("Other", 14))
	_paint()
	var first: Array = await _save()
	print("  Save Castle: %s" % first[0])
	_paint(1)
	_store.keeps = true
	_store.write_now()
	await _frames(10)
	var said: String = await _say("open_model", {"name": "Other", "save_first": "Castle.ldr"})
	await _settled()
	print("  open_model Other (save_first Castle.ldr): %s; now “%s”" % [said.get_slice("\n", 0).left(120),
		_store.title])
	# Edit › Undo with nothing left but the open: the bar's reopen.
	var undone: bool = _builder.undo()
	if not undone:
		undone = await _bar.reopen()
	await _settled()
	_store.keeps = false
	(_bar.get("_name") as LineEdit).text = _store.title
	print("  undo of the open: %s, “%s”, %d parts, own %s" % [undone, _store.title, _world.brick_count(),
		_own().get_file()])
	_paint(2)
	var saved: Array = await _save()
	var text: String = _bytes(path).get_string_from_utf8()
	print("  Save: %s \"%s\"" % [saved[0], str(saved[1]).left(120)])
	if _check("the undo of the open put Castle back", undone and _store.title == "Castle"):
		_check("after the undo of an open, Castle.ldr has no journal line", not text.contains("!BRICKWORKS JOURNAL"))
		_check("…and its three parts, the three paints in it", text.count("3001.dat") == 3
			and text.count("1 2 ") + text.count("1 25 ") >= 3)
		_check("…and Save wrote it (not asked about a file only this window wrote)", bool(saved[0]))
		# Once more: an open over it, undone, saved.
		_paint(0)
		_store.keeps = true
		_store.write_now()
		await _frames(10)
		said = await _say("open_model", {"name": "Other", "save_first": "Castle.ldr"})
		await _settled()
		var again: bool = await _bar.reopen()
		await _settled()
		_store.keeps = false
		(_bar.get("_name") as LineEdit).text = _store.title
		_paint(1)
		saved = await _save()
		text = _bytes(path).get_string_from_utf8()
		print("  INFO second open undone (%s), Save %s: Castle.ldr has %d journal lines, %d parts, first line \"%s\""
			% [again, saved[0], text.count("!BRICKWORKS JOURNAL"), text.count("3001.dat"),
			text.get_slice("\n", 0).left(50)])
		# docbind3: the second round counted too.
		_check("second round: Castle.ldr has no journal line, its first line the model's, every part",
			again and not text.contains("!BRICKWORKS JOURNAL") and text.begins_with("0 Castle")
			and text.count("3001.dat") == 3)
	_forget_record()
	_dismiss()
