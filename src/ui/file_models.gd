## The Model tab's rows for someone else's LDraw file: the file's sub-models,
## each once (APP_UX15 F6, modeltree).
##
## The tree lists a model's copies, a row each ("a wheels", "a wheels (copy
## 2)"), sorted by name and named by title: to an LDraw builder opening their
## .mpd that read as a tally, and a second use as a second sub-model. LDCad's
## models group "displays all the models contained in the current file";
## MLCad orders its list by the file's sequence. So for a file someone else
## wrote, a row a `0 FILE` section, named as its FILE line names it, in the
## file's order, how many times the model places it after its name ("×2"),
## and its placed copies under it, each said by where it is placed ("in Tow
## Truck.ldr, line 9"), so a copy is never read as a sub-model of its own. A
## section nothing places is a row too, "not placed", where it was nowhere.
## The file's parts (a FILE that is a part, LdrModel.embedded_parts) are no
## sub-model, and are not listed. A sub-model made here after the open, or
## renamed, which the file has no section for, goes after the file's, by its
## name.
##
## Worked out from what the tree already reads (Assemblies.tree), the file
## the model was opened from (ModelStore.opened_source) and the sections a
## write carries as nothing places them (ModelStore.unplaced_sections), so
## the rows say what an export writes.
class_name FileModels
extends RefCounted


## One sub-model's row.
class Row extends RefCounted:
	## Its name as the file's FILE line has it ("Z Chassis.ldr"), or the
	## definition's where the file has none.
	var name: String = ""
	## The definition its copies are of; "" for a section nothing places.
	var definition: String = ""
	## Its section's key in the file (LdrModel.section_key); "" for none.
	var key: String = ""
	## Each copy the model places, in the order they are numbered (across the
	## model, as the file places them).
	var uses: Array[Assemblies.Item] = []
	## Where its FILE line is in the file: the rows' order.
	var at: int = -1
	## A section nothing places: how many parts its own lines place.
	var lines: int = 0


## The rows for the model whose tree is [param root], opened from [param
## source] (null: none, and no rows), with [param unplaced] the keys of the
## sections nothing in it is read through and [param files] the file name of
## each definition (BrickWorld.section_files).
static func rows(root: Assemblies.Item, source: SourceFile, unplaced: Array,
		files: Dictionary) -> Array[Row]:
	var out: Array[Row] = []
	if source == null or not has_submodels(source):
		return out
	var by_def: Dictionary = {}
	var stack: Array[Assemblies.Item] = []
	stack.append_array(root.children)
	while not stack.is_empty():
		var item: Assemblies.Item = stack.pop_back()
		stack.append_array(item.children)
		var row: Row = by_def.get(item.name)
		if row == null:
			row = Row.new()
			row.definition = item.name
			by_def[item.name] = row
			out.append(row)
		row.uses.append(item)
	var claimed: Dictionary = {}
	for row: Row in out:
		row.uses.sort_custom(func(a: Assemblies.Item, b: Assemblies.Item) -> bool:
			return a.copy < b.copy if a.copy != b.copy else a.path < b.path)
		# Its section: where a copy the file placed was read from, else the
		# file name the open gave its definition.
		for use: Assemblies.Item in row.uses:
			var key: String = str(source.unit_sections.get(use.path, ""))
			if source.sections.has(key):
				row.key = key
				break
		if row.key.is_empty() and files.has(row.definition):
			var named: String = LdrModel._key(str(files[row.definition]))
			if source.sections.has(named):
				row.key = named
		if not row.key.is_empty() and not claimed.has(row.key):
			claimed[row.key] = true
			row.name = file_name(source, row.key)
			row.at = int((source.sections[row.key] as Array)[0])
		else:
			row.key = ""
			row.name = row.definition
	for key: Variant in unplaced:
		var section: String = str(key)
		if claimed.has(section) or section == source.main_key or not source.sections.has(section) \
				or _is_part(source, section):
			continue
		var row := Row.new()
		row.key = section
		row.name = file_name(source, section)
		row.at = int((source.sections[section] as Array)[0])
		row.lines = _parts_in(source, section)
		out.append(row)
	out.sort_custom(func(a: Row, b: Row) -> bool:
		if (a.at < 0) != (b.at < 0):
			return a.at >= 0
		if a.at != b.at:
			return a.at < b.at
		return a.name.naturalnocasecmp_to(b.name) < 0)
	return out


## Whether [param source] has a section besides the model's own that is no
## part: a file of sub-models, which the Model tab lists as its file.
static func has_submodels(source: SourceFile) -> bool:
	for key: String in source.sections:
		if key != source.main_key and not _is_part(source, key):
			return true
	return false


## How a person reads the copy at [param path] of someone else's file (the
## store's, ModelStore.opened_source) outside the Model tab: as the tab names
## it, the file's name for its sub-model ("Z Chassis.ldr"), and where the
## model places that sub-model more than once, the one this copy is in,
## "Z Chassis.ldr in m cab.ldr", or where that one holds more than one of
## it, which of them all it is, "a wheels.ldr, 2 of 2": brief, never "(copy
## 2)", and never one name for two copies, as a session finds a copy by it.
## With [param alone], its name only (a step of the path over the model,
## which says where already). "" for a model that is no such file: its words
## are Assemblies.numbered's.
static func copy_said(path: String, alone: bool, assemblies: Assemblies, store: ModelStore) -> String:
	var source: SourceFile = store.opened_source() if store != null else null
	if source == null or path.is_empty() or assemblies == null or not _has_submodels_kept(source):
		return ""
	var def: String = Assemblies.definition(Assemblies.leaf(path))
	var name: String = _def_name(path, source, assemblies.world)
	if alone:
		return name
	var parent: String = Assemblies.parent_of(path)
	var copies: Array[String] = []
	var beside: int = 0
	for other: String in assemblies.paths():
		if Assemblies.definition(Assemblies.leaf(other)) == def:
			copies.append(other)
			if Assemblies.parent_of(other) == parent:
				beside += 1
	if copies.size() <= 1:
		return name
	if beside <= 1:
		var where: String = file_name(source, source.main_key) if parent.is_empty() \
			else _def_name(parent, source, assemblies.world)
		return TranslationServer.translate("%s in %s") % [name, where]
	copies.sort_custom(func(a: String, b: String) -> bool:
		var copy_a: int = Assemblies.copy_of(Assemblies.leaf(a))
		var copy_b: int = Assemblies.copy_of(Assemblies.leaf(b))
		return copy_a < copy_b if copy_a != copy_b else a < b)
	return TranslationServer.translate("%s, %d of %d") % [name, copies.find(path) + 1, copies.size()]


## What the lines of a section nothing places place, to be read under its row
## in the Model tab: each part by its number and name ("3001 " and "Brick
## 2×4"), each sub-model by its FILE name, and how many of each, in the order
## the lines first name them. [{"lead", "words", "count"}].
static func unplaced_parts(source: SourceFile, key: String, library: PartLibrary) -> Array:
	var out: Array = []
	if not source.sections.has(key):
		return out
	var by: Dictionary = {}
	var span: Array = source.sections[key]
	for n: int in range(int(span[0]), int(span[1])):
		var line: String = source.original[n].trim_suffix("\r")
		if not _is_placing(line):
			continue
		var reference: String = LdrModel.reference_of(line)
		var section: String = LdrModel._key(reference)
		var lead: String = ""
		var words: String = ""
		if source.sections.has(section) and not _is_part(source, section):
			words = file_name(source, section)
		else:
			var number: String = reference.replace("\\", "/").get_file().get_basename()
			var info: PartLibrary.PartInfo = null
			if library != null:
				info = library.parts.get(library.resolve(number))
				if info == null:
					info = library.parts.get(number.to_lower())
			lead = number + " "
			words = PartsBin.said_name(info) if info != null else ""
			if words.is_empty():
				lead = ""
				words = number
		var said: String = lead + words
		if not by.has(said):
			by[said] = {"lead": lead, "words": words, "count": 0}
			out.append(by[said])
		by[said]["count"] = int(by[said]["count"]) + 1
	return out


## [method has_submodels], asked once a source: every copy a list names asks.
static func _has_submodels_kept(source: SourceFile) -> bool:
	var id: int = source.get_instance_id()
	if not _kept_has.has(id):
		if _kept_has.size() > 32:
			_kept_has.clear()
		_kept_has[id] = has_submodels(source)
	return bool(_kept_has[id])


static var _kept_has: Dictionary = {}


## The file's name for the sub-model the copy at [param path] is of: its
## section's, where the copy was read from one; else the name the open gave
## its definition (BrickWorld.section_files); else the definition's.
static func _def_name(path: String, source: SourceFile, world: BrickWorld) -> String:
	var key: String = str(source.unit_sections.get(path, ""))
	if source.sections.has(key):
		return file_name(source, key)
	var def: String = Assemblies.definition(Assemblies.leaf(path))
	if world != null and world.section_files.has(def):
		return str(world.section_files[def])
	return def


## A section's name as its FILE line writes it, the model's own too.
static func file_name(source: SourceFile, key: String) -> String:
	var span: Array = source.sections[key]
	var first: String = source.original[int(span[0])].trim_suffix("\r")
	return LdrModel.file_name_of(first) if LdrModel.section_word(first) == "FILE" else key


## Where the copy at [param path] is placed, as an LDraw builder finds it:
## "in Tow Truck.ldr, line 9", by the sub-model it is in ([param names]:
## definition -> its row's name) and the line that places it, the model's
## own by [param main]. A copy made here has no line: "in Tow Truck.ldr".
static func placed_words(source: SourceFile, path: String, names: Dictionary, main: String,
		say: Callable) -> String:
	var parent: String = Assemblies.parent_of(path)
	var where: String = main if parent.is_empty() \
		else str(names.get(Assemblies.definition(Assemblies.leaf(parent)),
			Assemblies.definition(Assemblies.leaf(parent))))
	var line: int = int(source.unit_lines.get(path, -1)) if source != null else -1
	if line >= 0 and line < source.original.size() and _is_placing(source.original[line]):
		return str(say.call("in %s, line %d")) % [where, line + 1]
	return str(say.call("in %s")) % where


## Whether [param line] places something (a type 1 line): a copy's line
## number is said only where it is one.
static func _is_placing(line: String) -> bool:
	var words: PackedStringArray = LdrModel._fields(line.strip_edges())
	return words.size() >= 15 and words[0] == "1"


## Whether a section is one of a library's files the file carries (a part,
## a subpart, a primitive: its header says so, as LdrModel.parse reads it),
## which is no sub-model of the author's.
static func _is_part(source: SourceFile, key: String) -> bool:
	var span: Array = source.sections[key]
	var head := PackedStringArray()
	for n: int in range(int(span[0]) + 1, mini(int(span[1]), int(span[0]) + 17)):
		head.append(source.original[n].trim_suffix("\r"))
	return LdrModel.declares_part(head) or LdrModel.declares_library_file(head)


## How many parts a section's own lines place (type 1 lines).
static func _parts_in(source: SourceFile, key: String) -> int:
	var span: Array = source.sections[key]
	var count: int = 0
	for n: int in range(int(span[0]), int(span[1])):
		if _is_placing(source.original[n]):
			count += 1
	return count
