## docspine: the document spine, one document (docmodel.md, section 4, step 1).
## The window's model held as a ModelDocument by its DocumentManager, with no
## change in what the app does.
##
##   godot --headless --path . --script src/dev/docspine_probe.gd -- \
##     [--ds-cases=spine,ids,record,restore,savenote,camera,tools]
##
##   spine    Main's "Documents" holds one document and one tab of the whole
##            model; the document's world, builder and store are Main's own
##            objects, and DocumentManager.active_doc(main) is that document.
##   ids      the document's id is a document's id; the same through edits,
##            an undo and a design's name (the same model); another, never
##            seen before, for each model opened, File › New and Clear.
##   record   the autosave's record (autosave_file.json) says the document the
##            autosave is, "doc", and nothing else of it moves.
##   restore  a start's restore brings the work back as the document the record
##            says, the world cleared for it all the same: from the autosave,
##            and from a Save made after it; not from a record of another
##            autosave, nor one whose "doc" is no document's id.
##   savenote a Save's note says the document it saved, apart from the record's
##            "doc", which is its autosave's (spinerev F1): A autosaved, B opened
##            and saved before its own autosave, then killed, comes back from
##            the Save as B; that Save refused, A's work comes back as A. And
##            the last Save's note as later records carry it ("last_doc"): a
##            record stored without its autosave brings the Save back as the
##            document the Save was of, not the record's autosave's.
##   camera   CadCamera.state() put back by put_state(), eased there, upright
##            and turned, in perspective and straight on.
##   tools    a session's tool (AppTools parts_list) reads the model through the
##            active document: the parts Main's own world holds.
extends SceneTree

const OTHER := "res://vendor/omr/files/10194-1.mpd"
const CAR := "res://models/car.ldr"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _camera: CadCamera
var _cases: PackedStringArray = PackedStringArray(["spine", "ids", "record", "restore", "savenote", "camera",
	"tools"])
## Every document id seen, to say none comes again.
var _seen: Dictionary = {}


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
		if arg.begins_with("--ds-cases="):
			_cases = arg.trim_prefix("--ds-cases=").split(",", false)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_camera = _main.get("_camera")
	Engine.max_fps = 60
	for case: String in _cases:
		print("")
		print("%s:" % case)
		match case:
			"spine":
				_spine()
			"ids":
				await _ids()
			"record":
				await _record()
			"restore":
				await _restore()
			"savenote":
				await _savenote()
			"camera":
				await _camera_case()
			"tools":
				await _tools()
			_:
				_check("%s is a case this probe knows" % case, false)
	print("")
	print("docspine probe: %s" % ("%d FAILED" % _failures if _failures > 0 else "0 FAIL"))
	quit(1 if _failures > 0 else 0)


func _docs() -> DocumentManager:
	return _main.get("_docs")


func _id() -> String:
	return DocumentManager.active_doc(_main).id


func _spine() -> void:
	var docs: DocumentManager = _docs()
	_check("Main holds a DocumentManager", docs != null)
	if docs == null:
		return
	_check("it is Main's child \"Documents\"", docs.get_parent() == _main and docs.name == &"Documents")
	_check("one document, one tab (%d, %d)" % [docs.docs.size(), docs.views.size()],
		docs.docs.size() == 1 and docs.views.size() == 1)
	var view: DocView = docs.active()
	_check("the tab shown is the one tab, of the whole model",
		view != null and view == docs.views[0] and view.lens.is_empty() and view.doc == docs.docs[0])
	var doc: ModelDocument = view.doc
	_check("its world is Main's", is_same(doc.world, _world))
	_check("its builder is Main's", is_same(doc.builder, _builder))
	_check("its store is Main's", is_same(doc.store, _store))
	_check("DocumentManager.active_doc(main) is it", is_same(DocumentManager.active_doc(_main), doc))
	_check("its id is a document's id (%s)" % doc.id, ModelDocument.is_id(doc.id))
	_check("a document's id is never another's, made twice", ModelDocument.new_id() != ModelDocument.new_id())
	for bad: String in ["", "x", doc.id.to_upper(), "-" + doc.id.substr(1), doc.id + "0", "../" + doc.id.substr(3)]:
		_check("“%s” is no document's id" % bad, not ModelDocument.is_id(bad))


## A model in the world's place, by [param how]; the id now.
func _another(how: String) -> String:
	match how:
		"open":
			_main.call("_open", OTHER)
		"car":
			_main.call("_open", CAR)
		"new":
			_main.call("clear_model")
		"text":
			_store.open_text(FileAccess.get_file_as_string(CAR), "ds_text")
	await _frames(5)
	return _id()


func _ids() -> void:
	_seen[_id()] = true
	var gen: int = _world.generation()
	var first: String = await _another("car")
	_check("the car opened: another document (%s), the world cleared (%d -> %d)"
		% [first, gen, _world.generation()], not _seen.has(first) and _world.generation() > gen
		and ModelDocument.is_id(first))
	_seen[first] = true
	# Edits are the same model: painted, moved, undone.
	var brick: BrickWorld.Brick = null
	for each: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(each.id):
			brick = each
			break
	if brick != null:
		_check("a part painted", _builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1))
		await _frames(3)
		_check("a part painted: the same document", _id() == first)
		_builder.undo()
		await _frames(3)
		_check("the paint undone: the same document", _id() == first)
	else:
		_check("the car has a part to paint", false)
	_store.name_for_work("ds named")
	await _frames(3)
	_check("named for a design's work: the same document", _id() == first)
	for how: String in ["open", "new", "text", "car"]:
		var now: String = await _another(how)
		_check("%s: another document, never seen (%s)" % [how, now], not _seen.has(now) and ModelDocument.is_id(now))
		_seen[now] = true


func _settled(within_ms: int = 300000) -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		if not _world.is_being_laid() and _store.awaited.is_empty() and _store.written() \
				and (_store.get("_held") as Dictionary).is_empty():
			await _frames(10)
			return true
	return false


static func _record_now() -> Dictionary:
	var path: String = TabSession.path(ModelStore.OWN_FILE)
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


func _put_record(record: Dictionary) -> void:
	var file := FileAccess.open(TabSession.path(ModelStore.OWN_FILE), FileAccess.WRITE)
	file.store_string(JSON.stringify(record))
	file.close()


## A part of the model painted [param color]: true when it was.
func _paint(color: int) -> bool:
	for each: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(each.id) and each.color_code != color:
			return _builder.paint_brick(each.id, color)
	return false


## The car open, a part painted (the car as it ships is never restored: a
## first visit's), and its autosave landed, its record with it.
func _autosaved_car() -> bool:
	_store.keeps = true
	await _another("car")
	return _paint(4) and await _settled()


func _record() -> void:
	_check("the car's autosave landed", await _autosaved_car())
	var record: Dictionary = _record_now()
	_check("its record says the document: %s" % str(record.get("doc", "(none)")),
		str(record.get("doc", "")) == _id())
	_check("and what it said before: title, file, autosave (%s)" % str(record.keys()),
		record.has("title") and record.has("file") and record.has("autosave")
		and str(record["title"]) == _store.title
		and str(record["autosave"]) == ModelStore.md5_of(FileAccess.get_file_as_bytes(ModelStore.autosave())))
	var autosave: String = FileAccess.get_file_as_string(ModelStore.autosave())
	_check("the autosave itself names no document", not autosave.contains(_id()))


func _restore() -> void:
	_check("the car's autosave landed", await _autosaved_car())
	var was: String = _id()
	var record: Dictionary = _record_now()
	_check("its record says it (%s)" % str(record.get("doc", "")), str(record.get("doc", "")) == was)
	# As a start does: the autosave opened in place, the world cleared for it.
	var gen: int = _world.generation()
	var back: int = _store.restore()
	await _frames(5)
	_check("brought back: %d parts, the world cleared (%d -> %d)" % [back, gen, _world.generation()],
		back > 0 and _world.generation() > gen)
	_check("as the document it was (%s)" % _id(), _id() == was)
	# A record of another autosave: says nothing of this work.
	var other: String = ModelDocument.new_id()
	var apart: Dictionary = record.duplicate()
	apart["doc"] = other
	apart["autosave"] = "0".repeat(32)
	_put_record(apart)
	gen = _world.generation()
	back = _store.restore()
	await _frames(5)
	# Where the journal beside the autosave names this one by its bytes
	# (docbind3, ModelStore.JOURNAL_FILE), it says the document; without one,
	# nothing does.
	var journal: String = TabSession.path("autosave_journal.json")
	if FileAccess.file_exists(journal):
		_check("beside a record of another autosave: brought back (%d) as its document, by the journal that names it"
			% back, back > 0 and _world.generation() > gen and _id() == was)
		DirAccess.remove_absolute(journal)
		gen = _world.generation()
		back = _store.restore()
		await _frames(5)
	_check("beside a record of another autosave, no journal of it: brought back (%d), not as its document" % back,
		back > 0 and _world.generation() > gen and _id() != other and _id() != was and ModelDocument.is_id(_id()))
	# A record of this autosave whose "doc" is no document's id.
	var bad: Dictionary = record.duplicate()
	bad["doc"] = "../" + was.substr(3)
	_put_record(bad)
	back = _store.restore()
	await _frames(5)
	_check("a record whose doc is no id: brought back (%d) as a new document (%s)" % [back, _id()],
		back > 0 and ModelDocument.is_id(_id()) and _id() != str(bad["doc"]))
	# A Save made after the autosave: the start brings the Save back, as the
	# document the record beside the autosave says. Saved once under its name
	# (its autosave follows, under that name), then edited, its autosave
	# landed, and saved again: the second Save's note stays beside it.
	_check("the car's autosave landed again", await _autosaved_car())
	_check("saved as “ds saved”", _store.save_as("ds saved", true))
	_check("its autosave followed", await _settled())
	_check("painted again, its autosave landed", _paint(1) and await _settled())
	var saved_doc: String = _id()
	_check("saved again", _store.save_as("ds saved", true))
	await _frames(5)
	record = _record_now()
	_check("the record notes the Save (%s) and says the document" % str(record.get("saved_file", "")),
		str(record.get("saved_file", "")) == "ds saved.ldr" and str(record.get("doc", "")) == saved_doc
		and str(record.get("saved_doc", "")) == saved_doc)
	gen = _world.generation()
	var newer: Dictionary = _store.call("_saved_since")
	back = _store.restore()
	await _frames(5)
	_check("brought back from the Save (%s): %d parts" % [str(newer.get("path", "(none)")), back],
		not newer.is_empty() and back > 0 and _world.generation() > gen)
	_check("as the document it was (%s)" % _id(), _id() == saved_doc)
	_store.keeps = false


## spinerev F1 and its sibling: what a Save's note brings back is the document
## that Save was of, never the record's "doc" (its autosave's).
func _savenote() -> void:
	_check("A (the car) autosaved", await _autosaved_car())
	var a: String = _id()
	var a_sum: String = ModelStore.md5_of(FileAccess.get_file_as_bytes(ModelStore.autosave()))
	var b: String = await _another("open")
	_check("B opened as another document (%s, A %s)" % [b, a], b != a and ModelDocument.is_id(b))
	_check("B saved as “ds b” before its own autosave", _store.save_as("ds b", true))
	# Killed now: nothing lands after.
	_store.keeps = false
	var record: Dictionary = _record_now()
	_check("the record is A's autosave's (doc %s) with B's Save's note (saved_doc %s)"
		% [str(record.get("doc", "")), str(record.get("saved_doc", ""))],
		str(record.get("doc", "")) == a and str(record.get("saved_doc", "")) == b
		and str(record.get("autosave", "")) == a_sum and str(record.get("saved_file", "")) == "ds b.ldr")
	var newer: Dictionary = _store.call("_saved_since")
	var back: int = _store.restore()
	await _frames(5)
	_check("the start brings B back from its Save (%s): %d parts"
		% [str(newer.get("path", "(none)")).get_file(), back],
		str(newer.get("path", "")).get_file() == "ds b.ldr" and back > 0)
	_check("as B (%s), not A" % _id(), _id() == b)
	# That Save's file changed elsewhere since: refused, A's work comes back
	# from its autosave, as A (the record's "doc" is not B's).
	var file := FileAccess.open(ModelStore.SAVE_DIR + "ds b.ldr", FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string("0 changed elsewhere\r\n")
	file.close()
	_check("the record and A's autosave as the kill left them",
		_record_now() == record
		and ModelStore.md5_of(FileAccess.get_file_as_bytes(ModelStore.autosave())) == a_sum)
	newer = _store.call("_saved_since")
	back = _store.restore()
	await _frames(5)
	_check("B's Save changed elsewhere: A's autosave back instead (%d parts)" % back,
		newer.is_empty() and back > 0)
	_check("as A (%s), not B" % _id(), _id() == a)
	# The last Save's note as the records after it carry it. Saved as X, its
	# file opened again (Y), Y's autosave and record landed; the record stored
	# without that autosave (the web's copy), so the one before X's Save is on
	# disk: the start brings the Save back, as X.
	_check("the car autosaved again", await _autosaved_car())
	var x: String = _id()
	_check("saved as “ds last”", _store.save_as("ds last", true))
	# The autosave before the Save, moved aside (its time kept) as the web's
	# storage keeps it while what follows is not stored.
	var aside: String = ModelStore.autosave() + ".ds_aside"
	_check("the autosave before the Save kept aside",
		DirAccess.rename_absolute(ModelStore.autosave(), aside) == OK)
	var before: String = ModelStore.md5_of(FileAccess.get_file_as_bytes(aside))
	_check("its autosave followed", await _settled())
	_main.call("_open", ModelStore.SAVE_DIR + "ds last.ldr")
	await _frames(5)
	var y: String = _id()
	_check("“ds last” opened again from its file: another document (%s, X %s)" % [y, x],
		y != x and ModelDocument.is_id(y))
	_check("its autosave landed", await _settled())
	_store.keeps = false
	record = _record_now()
	_check("its record is its autosave's (doc %s) and carries X's Save (last_doc %s)"
		% [str(record.get("doc", "")), str(record.get("last_doc", ""))],
		str(record.get("doc", "")) == y and str(record.get("last_doc", "")) == x
		and str(record.get("last_after", "")) == before)
	DirAccess.remove_absolute(ModelStore.autosave())
	_check("the autosave before the Save on disk again",
		DirAccess.rename_absolute(aside, ModelStore.autosave()) == OK)
	newer = _store.call("_saved_since")
	back = _store.restore()
	await _frames(5)
	_check("the start brings X's Save back (%s): %d parts" % [str(newer.get("path", "(none)")).get_file(), back],
		str(newer.get("path", "")).get_file() == "ds last.ldr" and back > 0)
	_check("as X, the document that Save was of (%s), not the record's autosave's (Y %s)" % [_id(), y],
		_id() == x)


func _close(a: Dictionary, b: Dictionary) -> bool:
	for key: String in ["yaw", "pitch", "distance"]:
		if absf(float(a.get(key, 0.0)) - float(b.get(key, 0.0))) > 0.002:
			return false
	var fa: Array = a.get("focus", [0, 0, 0])
	var fb: Array = b.get("focus", [0, 0, 0])
	for i: int in 3:
		if absf(float(fa[i]) - float(fb[i])) > 0.002:
			return false
	return bool(a.get("square", false)) == bool(b.get("square", false)) \
		and absf(float(a.get("size", 0.0)) - float(b.get("size", 0.0))) < 0.01 \
		and str(a.get("frame", [])) == str(b.get("frame", []))


func _eased_to(kept: Dictionary, within: int = 600) -> bool:
	for _n: int in within:
		await process_frame
		if not _camera.is_moving() and _close(_camera.state(), kept):
			return true
	return false


func _camera_case() -> void:
	await _another("car")
	_camera.frame(AABB(Vector3(-200, 0, -200), Vector3(400, 200, 400)))
	await _frames(120)
	var kept: Dictionary = _camera.state()
	_check("state() names no view (%s)" % str(kept.keys()), not kept.has("name")
		and kept.has("yaw") and kept.has("pitch") and kept.has("distance") and kept.has("focus") and kept.has("square"))
	_camera.aim_at({"yaw": 2.0, "pitch": -0.3, "distance": 900.0, "focus": [120.0, 40.0, -60.0]})
	await _frames(120)
	_check("turned away", not _close(_camera.state(), kept))
	_camera.put_state(kept)
	_check("put_state() eases back to it", await _eased_to(kept))
	# Turned, as Build it turns a step.
	_camera.look_from(Vector3(0, -1, 0.2).normalized(), Vector3(0, 0, -1))
	await _frames(120)
	var turned: Dictionary = _camera.state()
	_check("a turned view keeps its turn (%s)" % str(turned.get("frame", "none")), turned.has("frame"))
	_camera.upright()
	await _frames(120)
	_camera.put_state(turned)
	_check("put back turned", await _eased_to(turned))
	# Straight on.
	_camera.upright()
	_camera.square_on(true)
	await _frames(120)
	var square: Dictionary = _camera.state()
	_check("straight on: square and its size (%s)" % str(square.get("size", "none")),
		bool(square.get("square", false)) and float(square.get("size", 0.0)) > 0.0)
	_camera.square_on(false)
	_camera.aim_at({"yaw": 0.5, "pitch": 0.6, "distance": 500.0, "focus": [0.0, 0.0, 0.0]})
	await _frames(120)
	_camera.put_state(square)
	_check("put back straight on (%s)" % str(_camera.is_square_on()),
		await _eased_to(square) and _camera.is_square_on())
	_camera.square_on(false)


func _tools() -> void:
	await _another("car")
	var tools := AppTools.new()
	tools.app = _main
	var said: String = str(await tools.run("parts_list", {}))
	var stock: Inventory = Inventory.of(_world, _main.get("_library"), _store.scenery)
	var counted: String = Counted.of(stock.pieces, "piece")
	_check("parts_list counts Main's own world (%s): %s" % [counted, said.get_slice("\n", 0)],
		stock.pieces > 0 and said.begins_with(counted + " in "))
