## A model the studio kept by its own name, or renamed, opens again under that
## name and a Save after makes no copy (keepA, the lead's note from toolsB).
##
## A reopened model's tab takes its title from the file's first line
## (ModelStore._title_of), not the file's name. So a dropped file whose first
## line says "0 Corner Shop", called "corner_shop" by its file's name and kept
## so (KeepByName, uxaudit15 #3), must be written with that name on its first
## line, or the next open titles it "Corner Shop" and its Save writes a second
## file. The same for a tool's result begun as "fox", and for a kept model
## renamed "Robin's tower" in File › Open (ModelStore.rename_saved, uxaudit15
## #8). Each: kept or renamed, its file's first line its name; closed, opened
## again in a tab of its own as File › Open opens it, called by that name and
## bound to that file; a part put down and Saved once: still one file, under
## one name, holding every part.
##
##   tools/probe.sh keep_reopen_probe
##   godot --headless --path . --script src/dev/keep_reopen_probe.gd
extends "res://src/dev/doctabs_probe.gd"

## A file as a person drops it on the page: its own first line, its own author.
const DROPPED := "0 Corner Shop\n0 Name: corner_shop.ldr\n0 Author: A Builder\n"


func _initialize() -> void:
	_cases = PackedStringArray(["dropped", "result"])
	super._initialize()


func _store() -> ModelStore:
	return _main.get("_store")


## Ten parts in a row, as LDraw lines.
static func _parts() -> String:
	var lines: PackedStringArray = []
	for n: int in 10:
		lines.append("1 4 %d -24 0 1 0 0 0 1 0 0 0 1 3001.dat" % (n * 80 - 400))
	return "\n".join(lines) + "\n"


## Opened as the web opens a dropped file (Main._open_given): read, laid in a
## tab of its own, called by its file's name, bound to no file.
func _drop(text: String, called: String) -> void:
	var by: Builder.Intent = Builder.carry()
	await _bar.until_landed()
	var beside: Variant = _main.call("_document_for_open")
	if beside is ModelDocument:
		by.ticket = (beside as ModelDocument).ticket()
	var into: ModelStore = _store()
	var result: Dictionary = await into.open_text_fetched(by, text, called, null, null, called)
	_bar.opened.emit(int(result["placed"]))
	await _settled()


## The model shown kept by its name now (KeepByName's look as the window is
## left), then: its file's first line its name; closed, opened again fresh,
## called so and bound to it; a part more and a Save: one file, one name.
func _kept_reopened(what: String) -> String:
	_main.set("keep_for_probe", true)
	var keeper: Node = _main.get("_keep_by_name")
	var store: ModelStore = _store()
	var was: String = store.title
	await keeper.call("look", true)
	await _settled()
	store = _store()
	var path: String = store.own_file()
	var said: String = ModelStore.title_in(FileAccess.get_file_as_string(path), path.get_file()) if not path.is_empty() else ""
	_check("%s \"%s\" kept by its name: %s, its title as an open reads it \"%s\"" % [what, was, path.get_file(), said],
		not path.is_empty() and store.title == was and said == was and path.get_file().get_basename() == was)
	return await _reopened_saved(path, was, what)


## [param path], the model called [param name], closed and opened again in a
## tab of its own, a part put down, Saved once: one file, under one name.
func _reopened_saved(path: String, name: String, what: String) -> String:
	var shown: DocView = _docs.active()
	await _open(MODELS + "tabs_a.ldr")
	_docs.remove(shown)
	await _settled()
	await _open(path)
	var store: ModelStore = _store()
	_check("...%s closed and opened again: called \"%s\", bound to %s" % [what, store.title, store.own_file().get_file()],
		store.title == name and store.is_own_file(path))
	var before: PackedStringArray = DirAccess.get_files_at(MODELS)
	var hand: Builder = _main.get("_builder")
	var at := Vector3(-600.0 + float(_touched) * 160.0, -24.0, -600.0)
	_touched += 1
	Builder.by(Builder.carry(), func() -> int: return hand.put_part("3001", 4, Transform3D(Basis.IDENTITY, at)))
	store.touch()
	_bar.show_unsaved()
	await _frames(3)
	var on_plate: int = store.world.brick_count() - store.scenery.size()
	await _bar.call("_on_save", store.model_now())
	await _settled()
	var after: PackedStringArray = DirAccess.get_files_at(MODELS)
	var named: Array = []
	for file: String in after:
		if file.ends_with(".ldr") and ModelStore.title_in(FileAccess.get_file_as_string(MODELS + file), file) == name:
			named.append(file)
	var added: Array = Array(after).filter(func(file: String) -> bool: return not before.has(file))
	var parts: int = 0
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.strip_edges().begins_with("1 "):
			parts += 1
	# The saved models as File › Open lists them, each with the title an open
	# gives it, and the tabs as the strip names them.
	var listed: PackedStringArray = []
	for file: String in after:
		if file.ends_with(".ldr") and not file.begins_with("tabs_"):
			listed.append("%s=%s" % [file, ModelStore.title_in(FileAccess.get_file_as_string(MODELS + file), file)])
	print("        files: %s; tabs %s" % [", ".join(listed), ", ".join(_titles())])
	_check("...a part more and a Save: no new file (%s), one file called \"%s\" (%s), with all %d parts"
		% [added, name, named, parts], added.is_empty() and named == [path.get_file()] and parts == on_plate
		and on_plate >= 11 and not store.has_unsaved_work())
	return path


## How many parts the reopened models were given, each in its own place.
var _touched: int = 0


func _case_dropped() -> void:
	await _drop(DROPPED + _parts(), "corner_shop")
	var kept: String = await _kept_reopened("a dropped file")
	# Renamed in File › Open: its first line follows, and it opens so again.
	var why: String = _store().rename_saved("corner_shop", "Robin's tower")
	await _settled()
	var renamed: String = MODELS + "Robin's tower.ldr"
	var said: String = ModelStore.title_in(FileAccess.get_file_as_string(renamed), renamed.get_file())
	_check("renamed \"Robin's tower\": %s, its title as an open reads it \"%s\", %s gone" % [why if not why.is_empty() else "renamed",
		said, kept.get_file()], why.is_empty() and said == "Robin's tower" and not FileAccess.file_exists(kept))
	await _reopened_saved(renamed, "Robin's tower", "the renamed model")


func _case_result() -> void:
	# Begun under its file's name, as a tool's result is (Main._brickify_lands).
	await _bar.call("ask_for_new", true)
	await _settled()
	_store().begin("fox")
	await _settled()
	var first: Builder = _main.get("_builder")
	for n: int in 10:
		Builder.by(Builder.carry(), func() -> int:
			return first.put_part("3001", 25, Transform3D(Basis.IDENTITY, Vector3(float(n * 80 - 400), -24.0, 400.0))))
	_store().touch()
	await _frames(3)
	await _kept_reopened("a tool's result")
