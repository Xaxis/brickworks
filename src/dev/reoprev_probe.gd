## reoprev: an independent review of reopencheck (save_model writes over the
## model's own file; check_design of a model opened; a refused attach's
## offered mates), run alike on pre261, reopencheck and reopencheck merged
## with twowin3. Every save here is a session's save_model over the MCP
## socket (a fresh CommandSocket per case: a later session), or the
## person's Save (the bar's). "Another window" is a write of the file's
## bytes, a second and more later or in the same second at the same size.
##   godot --headless --path . --script src/dev/reoprev_probe.gd
##   REOPREV_CASES=opened,bench,named,elsewhere_later,elsewhere_same,elsewhere_bench,
##     elsewhere_looks,submodel,person_after,model_after,plain,mates
##   REOPREV_MODELS=/abs/a.mpd,/abs/b.ldr (plain's models)  REOPREV_OUT=/abs/dir
## Checks marked INV hold on every tree (a save from elsewhere is never lost,
## a file only named is never written); BR checks are what the change claims.
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 5400.0
const GATEHOUSE := "res://tests/fixtures/steps/gatehouse.mpd"

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _socket: CommandSocket
var _rpc_id: int = 0
var _out: String = ""
var _tag: String = ""
var _tree: String = ""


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
		print("reoprev probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	_out = OS.get_environment("REOPREV_OUT")
	var reo: bool = (load("res://src/assembly/attach.gd") as Script).get_script_method_list().any(
		func(m: Dictionary) -> bool: return str(m["name"]) == "mates")
	var tw3: bool = "took_elsewhere" in _store
	_tree = ("merged" if reo and tw3 else "reopencheck" if reo else "twowin3" if tw3 else "pre261")
	print("TREE %s" % _tree)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	var cases: Array = Array(OS.get_environment("REOPREV_CASES").split(",", false))
	if cases.is_empty():
		cases = ["opened", "bench", "named", "elsewhere_later", "elsewhere_same", "elsewhere_bench",
			"elsewhere_looks", "deleted", "submodel", "person_after", "model_after", "mates", "plain"]
	for name: String in cases:
		_tag = name
		print("\n== %s" % name)
		var before: int = _failures
		var started: int = Time.get_ticks_msec()
		if has_method("_case_" + name):
			await call("_case_" + name)
		else:
			_check("no such case %s" % name, false)
		print("CASE %s: %s (%.1f s)" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before), (Time.get_ticks_msec() - started) / 1000.0])
	print("\nreoprev probe [%s]: %d checks, %s" % [_tree, _checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- sessions, files and acts ---------------------------------------------------------


## A later session: a socket of its own, so nothing this one saved before counts.
func _session() -> void:
	if _socket != null:
		_socket.queue_free()
		await _frames(2)
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	await _frames(2)


func _say(tool: String, arguments: Dictionary) -> String:
	var said: String = await _one(tool, arguments)
	var polls: int = 0
	var job := RegEx.create_from_string("job id=(\\d+)|\"id\": ?(\\d+)")
	while said.contains("is still going") and polls < 200:
		var found: RegExMatch = job.search(said)
		if found == null:
			break
		var id: String = found.get_string(1) if not found.get_string(1).is_empty() else found.get_string(2)
		await _frames(20)
		said = await _one("job", {"id": int(id)})
		polls += 1
	return said


func _one(tool: String, arguments: Dictionary) -> String:
	_rpc_id += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _rpc_id,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text := PackedStringArray()
	if answer is Dictionary:
		if (answer as Dictionary).has("error"):
			text.append("ERROR " + JSON.stringify(answer["error"]))
		for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
			if str((block as Dictionary).get("type", "")) == "text":
				text.append(str((block as Dictionary).get("text", "")))
	var lines: PackedStringArray = "\n".join(text).split("\n")
	while lines.size() > 1 and (lines[0].begins_with("Tab ") or lines[0].begins_with("Careful")):
		lines.remove_at(0)
	return "\n".join(lines)


static func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path)


static func _text(bytes: PackedByteArray) -> String:
	return bytes.get_string_from_utf8()


static func _put(path: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _keep(label: String, bytes: PackedByteArray) -> void:
	if _out.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_put(_out.path_join("%s_%s_%s.ldr" % [_tree, _tag, label]), bytes)


func _clear_models() -> void:
	var dir: DirAccess = DirAccess.open(MODELS)
	if dir == null:
		return
	for file: String in dir.get_files():
		dir.remove(file)


func _settled() -> void:
	for _n: int in 900:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(8)


## The saved model at [param path] opened by a session (open_model name=).
func _open(path: String) -> String:
	_main.call("clear_model")
	await _frames(4)
	var said: String = await _say("open_model", {"name": path.get_file().get_basename(),
		"discard_changes": true})
	await _settled()
	print("  open %s: %s" % [path.get_file(), said.get_slice("\n", 0).left(140)])
	return said


## A part painted, as the person paints one: [brick id, its colour now].
func _paint(index: int = 0) -> Array:
	var brick: BrickWorld.Brick = _world.bricks()[index]
	var colour: int = 4 if brick.color_code != 4 else 1
	var painted: bool = _builder.paint_brick(brick.id, colour)
	_store.touch()
	await _frames(4)
	print("  painted brick %d (%s) %d: %s" % [brick.id, brick.part_id, colour, painted])
	return [brick.id, colour]


## The person's Save, as the bar's: [saved, the store's refusal].
func _save() -> Array:
	var answer: Array = []
	_saved_into(answer)
	for _n: int in 900:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	return [not answer.is_empty() and bool(answer[0]), _store.refused]


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())


func _save_model(file: String) -> String:
	var said: String = await _say("save_model", {"name": file})
	print("  save_model %s: %s" % [file, said.get_slice("\n", 0).left(220)])
	return said


static func _written(said: String) -> bool:
	return said.begins_with("Written to")


## The text with one placing line's colour changed to another of the same
## number of digits: a save elsewhere the same size as the file.
static func _recoloured(text: String) -> String:
	var lines: PackedStringArray = text.split("\n")
	for n: int in lines.size():
		var words: PackedStringArray = lines[n].strip_edges().split(" ", false)
		if words.size() > 14 and words[0] == "1":
			var swap: Dictionary = {"4": "1", "1": "4", "15": "14", "14": "15", "71": "72",
				"72": "71", "0": "2", "2": "0", "7": "8", "8": "7", "19": "28", "28": "19"}
			var colour: String = words[1]
			var to: String = str(swap.get(colour, ""))
			if to.is_empty():
				to = str(int(colour) + 1) if str(int(colour) + 1).length() == colour.length() else ""
			if to.is_empty():
				continue
			lines[n] = lines[n].replace("1 %s " % colour, "1 %s " % to)
			return "\n".join(lines)
	return text


## Gatehouse as a file, under [param file] (its title's own file when empty).
func _gatehouse(title: String = "") -> String:
	var text: String = FileAccess.get_file_as_string(GATEHOUSE)
	if not title.is_empty():
		text = text.replace("0 Gatehouse\n", "0 %s\n" % title)
	return text


func _parts_of(path: String) -> PackedStringArray:
	return ModelStore._brick_lines(_text(_bytes(path)))


# -- cases ---------------------------------------------------------------------------


## The model's own file (its title's), opened, edited, save_model over it:
## written, and reopened every part as the edit left it.
func _case_opened() -> void:
	_clear_models()
	await _session()
	var path: String = ModelStore.saved_path("Gatehouse")
	_put(path, _gatehouse().to_utf8_buffer())
	await _open(path)
	var base: PackedStringArray = _parts_of(path)
	await _paint(0)
	var said: String = await _save_model(path.get_file())
	_check("BR save_model over the file it was opened from writes it", _written(said))
	var after: PackedStringArray = _parts_of(path)
	_keep("after", _bytes(path))
	_check("INV the file holds as many parts as before (%d, %d)" % [base.size(), after.size()],
		after.size() == base.size())


## The "Bench" case: a file whose first line names its model otherwise than
## the file (as save_model "stall.ldr" of Market Stall writes). Opened, edited,
## save_model over it; edited again and save_model again (the same session),
## then the person's Save.
func _case_bench() -> void:
	_clear_models()
	await _session()
	var path: String = MODELS + "reoprev_bench.ldr"
	_put(path, _gatehouse("Bench").to_utf8_buffer())
	await _open(path)
	print("  title %s; Save writes %s" % [_store.title, ModelStore.saved_path(_store.title)])
	await _paint(0)
	var first: String = await _save_model(path.get_file())
	_check("BR first save_model over the file opened from (title Bench) writes it", _written(first))
	var once: PackedByteArray = _bytes(path)
	await _frames(70)
	OS.delay_msec(1100)
	await _paint(1)
	var second: String = await _save_model(path.get_file())
	var twice: PackedByteArray = _bytes(path)
	_keep("twice", twice)
	_check("BR a second save_model over it in the same session writes it too", _written(second))
	_check("BR ...and its bytes changed", twice != once)
	var offer: ReloadOffer = _main.get("_reload_offer")
	await _frames(90)
	_check("INV no reload offer says another window saved it (only this session did)",
		offer == null or not offer.showing())
	if offer != null and offer.showing():
		offer.dismiss()
	await _paint(2)
	var saved: Array = await _save()
	print("  person's Save: %s, refused \"%s\"; wrote %s" % [saved[0], str(saved[1]).left(160),
		ModelStore.saved_path(_store.title).get_file()])
	_check("INV the person's Save after save_model is not refused as saved elsewhere",
		bool(saved[0]) or not str(saved[1]).contains("since this one opened"))


## A file only named, never opened in this window: refused ("open it first")
## and its bytes as they were; after another model was opened over it too.
func _case_named() -> void:
	_clear_models()
	await _session()
	var other: String = MODELS + "reoprev_other.ldr"
	_put(other, _gatehouse("Other").to_utf8_buffer())
	var theirs: PackedByteArray = _bytes(other)
	_main.call("clear_model")
	await _frames(4)
	await _say("submit_design", {"bricks": [{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0}]})
	await _settled()
	var said: String = await _save_model(other.get_file())
	_check("INV save_model over a file only named is refused", not _written(said))
	_check("INV ...its bytes as they were", _bytes(other) == theirs)
	# Opened, then another model opened over it: the first is only named now.
	await _session()
	var mine: String = ModelStore.saved_path("Gatehouse")
	_put(mine, _gatehouse().to_utf8_buffer())
	await _open(other)
	await _open(mine)
	await _paint(0)
	said = await _save_model(other.get_file())
	_check("INV save_model over the model opened before this one is refused", not _written(said))
	_check("INV ...its bytes as they were", _bytes(other) == theirs)


## Opened; another window saves other parts more than a second later; edited
## here; save_model. Never written over.
func _case_elsewhere_later() -> void:
	await _elsewhere(ModelStore.saved_path("Gatehouse"), "", true)


## The same in the same second as the file was read here, at the same size.
func _case_elsewhere_same() -> void:
	await _elsewhere(ModelStore.saved_path("Gatehouse"), "", false)


## Opened from a file not its title's (Bench), another window's save later.
func _case_elsewhere_bench() -> void:
	await _elsewhere(MODELS + "reoprev_bench.ldr", "Bench", true)
	await _elsewhere(MODELS + "reoprev_bench.ldr", "Bench", false)


func _elsewhere(path: String, title: String, later: bool) -> void:
	_clear_models()
	await _session()
	var text: String = _gatehouse(title)
	for attempt: int in 6:
		_put(path, text.to_utf8_buffer())
		var put_at: int = FileAccess.get_modified_time(path)
		await _open(path)
		var theirs: PackedByteArray = _recoloured(text).to_utf8_buffer()
		if later:
			await _frames(30)
			OS.delay_msec(1100)
		_put(path, theirs)
		var same: bool = FileAccess.get_modified_time(path) == put_at
		print("  %s: theirs %d bytes, base %d; stamp %s the read's" % [
			"later" if later else "same second", theirs.size(), text.to_utf8_buffer().size(),
			"=" if same else "!="])
		if not later and not same:
			print("  not in the same second; again")
			continue
		await _paint(3)
		var said: String = await _save_model(path.get_file())
		var now: PackedByteArray = _bytes(path)
		_keep(("later" if later else "same") + "_" + path.get_file().get_basename(), now)
		_check("INV %s save elsewhere (%s): not written over" % ["a later" if later else
			"a same-second same-size", path.get_file()], now == theirs)
		_check("INV ...and save_model did not say it wrote it", not _written(said))
		return
	_check("could not make a same-second save", false)


## Another window changes only a step's name (a booklet look); here nothing
## then a paint; save_model each time. The look and the paint both kept.
func _case_elsewhere_looks() -> void:
	_clear_models()
	await _session()
	var path: String = ModelStore.saved_path("Gatehouse")
	var text: String = _gatehouse()
	_put(path, text.to_utf8_buffer())
	await _open(path)
	var looked: String = text.replace("0 STEP\n", "0 STEP\n0 !BRICKWORKS STEPNAME 1 Their name\n", )
	# The app's own look line: written by a Save of a named step; else a
	# comment the parts-only compare reads as no change.
	await _frames(30)
	OS.delay_msec(1100)
	_put(path, looked.to_utf8_buffer())
	var said: String = await _save_model(path.get_file())
	print("  unedited here, looks there: %s" % said.get_slice("\n", 0).left(160))
	_check("INV unedited here: the other's save on disk as it landed", _bytes(path) == looked.to_utf8_buffer())
	await _paint(0)
	said = await _save_model(path.get_file())
	var now: String = _text(_bytes(path))
	_keep("after", now.to_utf8_buffer())
	_check("INV edited here: their line kept, or not written (%s)" % said.get_slice("\n", 0).left(80),
		now.contains("Their name") or now == looked)


## A model of sub-models (Gatehouse's two), opened, a part painted, written by
## save_model and, from the same open and paint, by the person's Save: the
## same file (save_model writes as Save does). Then save_model under a
## sub-model's file name, one that exists and is another's: refused.
func _case_submodel() -> void:
	_clear_models()
	await _session()
	var path: String = ModelStore.saved_path("Gatehouse")
	_put(path, _gatehouse().to_utf8_buffer())
	await _open(path)
	await _paint(5)
	var said: String = await _save_model(path.get_file())
	var by_model: PackedByteArray = _bytes(path)
	_keep("save_model", by_model)
	_put(path, _gatehouse().to_utf8_buffer())
	await _session()
	await _open(path)
	await _paint(5)
	var saved: Array = await _save()
	var by_save: PackedByteArray = _bytes(path)
	_keep("save", by_save)
	if _written(said):
		_check("BR save_model wrote what Save writes (%d, %d bytes)" % [by_model.size(), by_save.size()],
			ModelStore._brick_lines(_text(by_model)) == ModelStore._brick_lines(_text(by_save)))
		_check("BR ...byte for byte", by_model == by_save)
		_check("INV the sub-models kept (FILE lines %d, %d)" % [_text(by_model).count("0 FILE "),
			_text(by_save).count("0 FILE ")], _text(by_model).count("0 FILE ") == _text(by_save).count("0 FILE "))
	else:
		print("  save_model refused here: %s" % said.left(160))
	# A sub-model's own file name, which another model has.
	var sub: String = MODELS + "wall.ldr"
	_put(sub, _gatehouse("Wall").to_utf8_buffer())
	var theirs: PackedByteArray = _bytes(sub)
	said = await _save_model("wall.ldr")
	_check("INV save_model under a sub-model's name, another's file: refused", not _written(said))
	_check("INV ...its bytes as they were", _bytes(sub) == theirs)


## Opened, unedited; its file deleted elsewhere (another window's Collection
## › Delete, a file manager); save_model: written again, or at least not
## told it "already holds" the model. And opened from a file not its title's
## (Bench), unedited, another window's save since: what save_model says.
func _case_deleted() -> void:
	_clear_models()
	await _session()
	var path: String = ModelStore.saved_path("Gatehouse")
	_put(path, _gatehouse().to_utf8_buffer())
	await _open(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("  deleted: there %s; unsaved work %s" % [FileAccess.file_exists(path), _store.has_unsaved_work()])
	var said: String = await _save_model(path.get_file())
	_check("INV a file deleted since it was opened: save_model writes it, or does not say it holds the model",
		FileAccess.file_exists(path) or not said.contains("already holds"))
	print("  after: there %s; unsaved work %s" % [FileAccess.file_exists(path), _store.has_unsaved_work()])
	_clear_models()
	await _session()
	var bench: String = MODELS + "reoprev_bench.ldr"
	var text: String = _gatehouse("Bench")
	_put(bench, text.to_utf8_buffer())
	await _open(bench)
	await _frames(30)
	OS.delay_msec(1100)
	var theirs: PackedByteArray = _recoloured(text).to_utf8_buffer()
	_put(bench, theirs)
	said = await _save_model(bench.get_file())
	_check("INV unedited here, saved elsewhere (Bench): the other's bytes kept", _bytes(bench) == theirs)
	_check("INV ...and not told the file holds the model as it stands here", not said.contains("already holds"))


## save_model then the person's Save, and the reverse, on the model's own file.
func _case_person_after() -> void:
	_clear_models()
	await _session()
	var path: String = ModelStore.saved_path("Gatehouse")
	_put(path, _gatehouse().to_utf8_buffer())
	await _open(path)
	await _paint(0)
	var said: String = await _save_model(path.get_file())
	await _frames(70)
	await _paint(1)
	var saved: Array = await _save()
	print("  then Save: %s, refused \"%s\"" % [saved[0], str(saved[1]).left(160)])
	_check("INV the person's Save after a session's save_model saves", bool(saved[0]))
	var offer: ReloadOffer = _main.get("_reload_offer")
	await _frames(90)
	_check("INV no reload offer after the two saves", offer == null or not offer.showing())
	await _paint(2)
	said = await _save_model(path.get_file())
	_check("BR save_model after the person's Save writes it", _written(said))
	var lines: PackedStringArray = _parts_of(path)
	await _session()
	await _open(path)
	var colours: int = 0
	for brick: BrickWorld.Brick in _world.bricks().slice(0, 3):
		colours += 1 if brick.color_code in [1, 4] else 0
	print("  reopened: %d parts, %d of the 3 painted in 4/1" % [_world.brick_count(), colours])
	_check("INV reopened: all 14 parts", lines.size() == 14)


## A save_model to a NEW name, then that file saved by another window, then
## save_model to it again (this session wrote it before).
func _case_model_after() -> void:
	_clear_models()
	await _session()
	var path: String = ModelStore.saved_path("Gatehouse")
	_put(path, _gatehouse().to_utf8_buffer())
	await _open(path)
	await _paint(0)
	var said: String = await _save_model("reoprev_copy.ldr")
	_check("a new name written", _written(said))
	var copy: String = MODELS + "reoprev_copy.ldr"
	await _frames(30)
	OS.delay_msec(1100)
	var theirs: PackedByteArray = _recoloured(_text(_bytes(copy))).to_utf8_buffer()
	_put(copy, theirs)
	await _paint(1)
	said = await _save_model("reoprev_copy.ldr")
	_check("LIVE? a session's own earlier file, saved elsewhere since: not written over",
		_bytes(copy) == theirs)


## Each model unedited: open_model, check_design {} and edit={}, save_model
## under the file it was opened from: the file byte for byte. Each model in
## its file's own name (its title differs) and in its title's file.
func _case_plain() -> void:
	var models: PackedStringArray = OS.get_environment("REOPREV_MODELS").split(",", false)
	for source: String in models:
		var text: String = FileAccess.get_file_as_string(source)
		if text.is_empty():
			_check("%s read" % source, false)
			continue
		var stem: String = source.get_file().get_basename()
		for where: String in ["file", "title"]:
			_clear_models()
			await _session()
			var path: String = MODELS + stem + ".ldr" if where == "file" \
				else ModelStore.saved_path(ModelStore.title_in(text, stem + ".ldr"))
			_put(path, _bytes(source))
			var put: PackedByteArray = _bytes(path)
			var opened: String = await _open(path)
			var parts: int = _world.brick_count()
			var check: String = ""
			var what_if: String = ""
			if where == "file":
				check = await _say("check_design", {})
				what_if = await _say("check_design", {"edit": {}})
				print("  check {}: %s" % check.get_slice("\n", 0).left(160))
				print("  check edit={}: %s" % what_if.get_slice("\n", 0).left(160))
				_check("INV %s: check_design {} meets no part of the model as already standing" % stem,
					not check.contains("already on the baseplate"))
				_check("INV %s: check_design edit={} meets none either" % stem,
					not what_if.contains("already on the baseplate"))
			var said: String = await _save_model(path.get_file())
			var now: PackedByteArray = _bytes(path)
			if now != put:
				_tag = "plain_%s_%s" % [stem, where]
				_keep("after", now)
				_tag = "plain"
			print("PLAIN %s %s: %d parts; title %s; %s; bytes %s" % [stem, where, parts, _store.title,
				said.get_slice("\n", 0).left(90), "same" if now == put else "CHANGED (%d -> %d)" % [
					put.size(), now.size()]])
			_check("INV %s (%s): opened unedited and save_model'd, the file byte for byte" % [stem, where],
				now == put)
			# An edit and its undo: nothing changed, yet it is written again?
			if where == "file":
				await _paint(0)
				_builder.undo()
				await _frames(6)
				said = await _save_model(path.get_file())
				now = _bytes(path)
				print("PLAIN %s edit+undo: %s; bytes %s" % [stem, said.get_slice("\n", 0).left(90),
					"same" if now == put else "CHANGED (%d -> %d)" % [put.size(), now.size()]])
				print("  parts lines %s" % ("same" if ModelStore._brick_lines(_text(now))
					== ModelStore._brick_lines(_text(put)) else "DIFFER"))


## A part asked onto a plinth's clip-bearing part by a connector that is not
## there: the refusal's offered mates, each checked as said (check_design),
## must build with nothing in anything; the carrot's also submitted.
func _case_mates() -> void:
	await _session()
	var plinths: Array = [
		["carrot, round brick on a brick", [{"part": "3002", "color": 70, "x": 0, "y": 0, "z": 0},
			{"part": "3062b", "color": 25, "x": 0, "y": 3, "z": 0, "name": "base"}],
			"33172c01", {"to": "base.open[0]", "by": "bar[1]"}],
		["carrot, round plate on a plate", [{"part": "3022", "color": 2, "x": 0, "y": 0, "z": 0},
			{"part": "6141", "color": 25, "x": 0, "y": 1, "z": 0, "name": "base"}],
			"33172c01", {"to": "base.open[0]", "by": "bar[1]"}],
		["carrot, axle asked", [{"part": "3002", "color": 70, "x": 0, "y": 0, "z": 0},
			{"part": "3062b", "color": 25, "x": 0, "y": 3, "z": 0, "name": "base"}],
			"33172c01", {"to": "base.axle[0]"}],
		["bar 3L, clip plate on a brick", [{"part": "3001", "color": 71, "x": 0, "y": 0, "z": 0},
			{"part": "60897", "color": 0, "x": 0, "y": 3, "z": 0, "name": "base"}],
			"87994", {"to": "base.axle[0]"}],
		["bar 3L, clip plate, wrong end", [{"part": "3001", "color": 71, "x": 0, "y": 0, "z": 0},
			{"part": "60897", "color": 0, "x": 0, "y": 3, "z": 0, "name": "base"}],
			"87994", {"to": "base.clip[0]", "by": "stud[0]"}],
		["bar 4L, horizontal clip plate on a plate", [{"part": "3022", "color": 72, "x": 0, "y": 0, "z": 0},
			{"part": "61252", "color": 0, "x": 0, "y": 1, "z": 0, "name": "base"}],
			"30374", {"to": "base.axle[0]"}],
		["antenna, round brick on a plate", [{"part": "3022", "color": 72, "x": 0, "y": 0, "z": 0},
			{"part": "3062b", "color": 15, "x": 0, "y": 1, "z": 0, "name": "base"}],
			"3957a", {"to": "base.axle[0]"}],
		["handle plate, clip tile on a plate", [{"part": "3022", "color": 72, "x": 0, "y": 0, "z": 0},
			{"part": "15712", "color": 0, "x": 0, "y": 1, "z": 0, "name": "base"}],
			"2540", {"to": "base.axle[0]"}],
	]
	for row: Array in plinths:
		var label: String = row[0]
		var plinth: Array = row[1]
		var part: String = row[2]
		var asked: Dictionary = row[3]
		print("\n-- %s" % label)
		_main.call("clear_model")
		await _frames(4)
		var bricks: Array = plinth.duplicate(true)
		bricks.append({"part": part, "color": 4, "attach": asked})
		var refused: String = await _say("check_design", {"bricks": bricks})
		var found: RegExMatch = RegEx.create_from_string("what does mate: (.*?)(\\.\\s|\\.$|\\n|$)").search(refused)
		print("  asked %s: %s" % [JSON.stringify(asked), refused.get_slice("\n", 0).left(300)])
		if found == null:
			print("  no mates offered")
			continue
		var offers: Array = []
		for one: String in found.get_string(1).split("; "):
			var words: String = one.strip_edges()
			words = RegEx.create_from_string("\\s*\\((the same spot|nearest)\\)\\s*$").sub(words, "")
			var parsed: Variant = JSON.parse_string("{" + words + "}")
			if parsed is Dictionary:
				offers.append(parsed)
			else:
				print("  could not read offer: %s" % words)
		print("  offered %d: %s" % [offers.size(), JSON.stringify(offers)])
		for offer: Dictionary in offers:
			var mate: Dictionary = offer.duplicate()
			var with: Array = plinth.duplicate(true)
			with.append({"part": part, "color": 4, "attach": mate})
			var checked: String = await _say("check_design", {"bricks": with})
			var first: String = checked.get_slice("\n", 0)
			print("  offer %s -> %s" % [JSON.stringify(mate), first.left(200)])
			_check("BR %s: offered %s builds (check: %s)" % [label, JSON.stringify(mate), first.left(80)],
				first.contains("bricks, buildable"))
			if label.begins_with("carrot, round"):
				_main.call("clear_model")
				await _frames(4)
				var built: String = await _say("submit_design", {"bricks": with})
				await _settled()
				var low: float = INF
				var plinth_top: float = -INF
				for brick: BrickWorld.Brick in _world.bricks():
					var mesh: Lbm.PartMesh = _main.get("_assistant").library.mesh_for(brick.part_id)
					if mesh == null:
						continue
					if brick.part_id == part:
						low = mesh.lowest_at(brick.transform)
					elif brick.part_id in ["3002", "3022"]:
						plinth_top = maxf(plinth_top, (brick.transform * mesh.bounds).end.y)
				print("    submitted: %s; carrot's lowest %.1f, plinth top %.1f" % [
					built.get_slice("\n", 0).left(120), low, plinth_top])
				_check("BR %s: submitted as offered, the carrot stands above the plinth" % label,
					low >= plinth_top - 0.5 and low != INF)
