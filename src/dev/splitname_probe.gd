## A copy a section split keeps its own name through Save and Open
## (splitname).
##
##   godot --headless --path . --script src/dev/splitname_probe.gd
##
## Sections made over MCP (suggest_sections, make_sections) split a
## sub-model built in its parent's steps into a piece in each section, each
## a copy under the sub-model's name. Each piece is a copy that went its own
## way, so a definition of its own as the file writes it
## (Assemblies.file_frames: "courtyard 1", "courtyard 1+"...). One whose
## parts all go on in one step was written as a section of that name
## (LdrModel.built_sections), and a file opened again names a section's
## copy by the section's title: the castle's "Lower part 4/courtyard" came
## back "courtyard 1++", and "Left side/gatehouse" as "gatehouse 1+++++"
## (unit_steps, red since wholekeep, 2026-11-22).
##
## Here the castle (its steps its own, as unit_steps makes them) and the
## four sets sections_probe makes sections of, each given the sections
## suggest_sections suggests, then saved and opened again: every sub-model
## by the name the person gave it, as many of each; every part in its
## colour and place; no section titled with a name no copy goes by; and
## saved again, byte for byte the first save.
##
## SPLITNAME_OUT=DIR keeps each model's first save and the names it opened
## again with (DIR/<model>.ldr, DIR/<model>.kinds). SPLITNAME_FROM=DIR
## opens those files instead (a checkout's from before, live's): each
## opens under the names that checkout read it back with, and is saved,
## opened again under them, and saved again byte for byte. SPLITNAME_ONLY=
## a model's name runs that one.
extends "res://src/dev/unit_steps_probe.gd"

const SETS: Array[String] = ["21016-1", "31025-1", "42093-1", "10179-1"]


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_library = _main.get("_library")
	_shell = _main.get("_shell")
	_verbs = _main.get("_verbs")
	_assemblies = _shell.assemblies
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	var only: String = OS.get_environment("SPLITNAME_ONLY")
	var from: String = OS.get_environment("SPLITNAME_FROM")
	var out: String = OS.get_environment("SPLITNAME_OUT")
	if not out.is_empty():
		DirAccess.make_dir_recursive_absolute(out)
	for model: String in ["castle"] + SETS:
		if not only.is_empty() and only != model:
			continue
		if from.is_empty():
			await _sectioned(model, out)
		else:
			await _reopened(model, from)
	if _failures == 0:
		print("splitname probe: all checks passed")
	else:
		print("splitname probe: %d checks failed" % _failures)
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## [param model] opened, its sections made over MCP, saved, opened again
## and saved again.
func _sectioned(model: String, out: String) -> void:
	print("\n%s" % model)
	var text: String = _text_of(model)
	if text.is_empty():
		_check("%s: its file is here" % model, false)
		return
	await _open(text, model)
	if model == "castle":
		# Its steps its own by one step edit, its towers and walls built in
		# its steps, as unit_steps' castle.
		var said: String = await _say("edit_steps", {"op": "next", "bricks": [_middle_part()]})
		await _frames(2)
		var parented: int = _world.unit_steps.values().filter(func(step: int) -> bool:
			return step == AuthorSteps.IN_PARENT).size()
		if not _check("%s: its steps its own (%s), %d copies built in its steps" % [model,
				said.get_slice("\n", 0), parented], AuthorSteps.any(_world, _store.scenery)
				and parented >= 9):
			return
	var suggested: String = await _say("suggest_sections", {})
	var made: String = await _say("make_sections", {})
	await _frames(4)
	var kinds: Dictionary = _by_kind(_by_path())
	var split: Array = _split_kinds(kinds)
	if not _check("%s: sections made (%s / %s), %d sub-models, %d split among sections" % [model,
			suggested.get_slice("\n", 0).left(60), made.get_slice("\n", 0).left(40),
			kinds.size() - 1, split.size()], made.begins_with("Made") or made.contains("Made ")):
		return
	var twice: Array = _numbered_twice()
	_check("%s: ...each copy of a sub-model its own number, as an opened file numbers them%s"
		% [model, "" if twice.is_empty() else ": " + ", ".join(twice.slice(0, 4))],
		twice.is_empty())
	var parts: Array = _parts_now()
	var saved: String = _store.to_text(model, true)
	await _again(model, saved, kinds, parts)
	if not out.is_empty():
		await _open(saved, model)
		_keep(out.path_join(model + ".ldr"), saved)
		_keep(out.path_join(model + ".kinds"), JSON.stringify(_by_kind(_by_path()), "", true))


## [param model]'s file as another checkout saved it, from [param from]:
## opened under the names it read it back with, then saved, opened again
## and saved again.
func _reopened(model: String, from: String) -> void:
	print("\n%s, as saved in %s" % [model, from])
	var file: String = from.path_join(model + ".ldr")
	var text: String = FileAccess.get_file_as_string(file)
	var theirs: Variant = JSON.parse_string(FileAccess.get_file_as_string(from.path_join(model + ".kinds")))
	if not _check("%s: its file and the names it opened with there (%s)" % [model, file],
			not text.is_empty() and theirs is Dictionary):
		return
	await _open(text, model)
	var kinds: Dictionary = _by_kind(_by_path())
	_check("%s: opens under the names it opened with there, %d sub-models%s" % [model,
		kinds.size() - 1, _unlike_kinds(_floats_to_ints(theirs), kinds)],
		kinds == _floats_to_ints(theirs))
	await _again(model, _store.to_text(model, true), kinds, _parts_now())


## [param saved], the model as [param kinds] and [param parts] say it was,
## opened again: the same names, parts and places; no section titled with a
## name no copy goes by; and saved again byte for byte.
func _again(model: String, saved: String, kinds: Dictionary, parts: Array) -> void:
	var titles: Array = _section_titles(saved)
	var named: Dictionary = {}
	for kind: String in kinds:
		for segment: String in kind.split("/", false):
			named[segment] = true
	# A name made from one a copy goes by ("courtyard 1++"), that none does
	# (a part file the model carries has a title of its own).
	var made := RegEx.create_from_string("^(.*) [0-9]+\\+*$")
	var nobody: Array = titles.filter(func(title: String) -> bool:
		var found: RegExMatch = made.search(title)
		return not named.has(title) and found != null and named.has(found.get_string(1)))
	_check("%s: saved, %d sections, none titled with a name no copy goes by%s" % [model,
		titles.size(), "" if nobody.is_empty() else ": " + ", ".join(nobody.slice(0, 4))],
		nobody.is_empty())
	await _open(saved, model)
	var now: Dictionary = _by_kind(_by_path())
	_check("%s: opened again, every sub-model by its name, as many of each (%d)%s" % [model,
		now.size() - 1, _unlike_kinds(kinds, now)], now == kinds)
	var back: Array = _parts_now()
	var lost: int = _missing(parts, back)
	var more: int = _missing(back, parts)
	_check("%s: ...and every part in its colour and place (%d; %d not back, %d new)" % [model,
		parts.size(), lost, more], lost == 0 and more == 0)
	var twice: String = _store.to_text(model, true)
	_check("%s: ...saved again, byte for byte the first (%d bytes%s)" % [model, saved.length(),
		"" if twice == saved else ", " + _first_unlike(saved, twice)], twice == saved)


## The file of [param model]: the castle as unit_steps gives it (its own,
## no STEP lines), else the set's from vendor/omr/files.
func _text_of(model: String) -> String:
	if model == "castle":
		return _as_own(FileAccess.get_file_as_string(CASTLE))
	var path: String = "res://vendor/omr/files/%s.mpd" % model
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## Each copy's number another copy of its sub-model has too, as "Lower part
## 3#1/north-east tower#1 = Lower part 4#1/north-east tower#1": a model's
## copies of a sub-model are numbered across the whole model (Assemblies
## .next_copy), and a file opened again numbers them so, so two of one
## number come back numbered anew and the next save is another file
## (sectmove: sections out left each piece of a split copy its number).
func _numbered_twice() -> Array:
	var by_number: Dictionary = {}  ## "def#n" -> {a copy's path: true}
	for path: String in _by_path():
		var at: String = ""
		for segment: String in Assemblies.segments(path):
			at = Assemblies.join(at, segment)
			var key: String = "%s#%d" % [Assemblies.definition(segment), Assemblies.copy_of(segment)]
			(by_number.get_or_add(key, {}) as Dictionary)[at] = true
	var out: Array = []
	for key: String in by_number:
		var copies: Array = (by_number[key] as Dictionary).keys()
		if copies.size() > 1:
			copies.sort()
			out.append(" = ".join(copies.slice(0, 2)))
	out.sort()
	return out


## The kinds ([method _by_kind]) a section split: one sub-model's name
## under two or more sections.
static func _split_kinds(kinds: Dictionary) -> Array:
	var under: Dictionary = {}
	for kind: String in kinds:
		if kind.count("/") >= 1:
			var leaf: String = kind.get_slice("/", kind.count("/"))
			under[leaf] = int(under.get(leaf, 0)) + 1
	return under.keys().filter(func(leaf: String) -> bool: return int(under[leaf]) >= 2)


## Each part not in the scenery as "part colour place", sorted.
func _parts_now() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var t: Transform3D = brick.transform
		var numbers := PackedStringArray()
		for v: Vector3 in [t.origin, t.basis.x, t.basis.y, t.basis.z]:
			for x: float in [v.x, v.y, v.z]:
				numbers.append(str(snappedf(x, 0.001) + 0.0))
		out.append("%s %d %s" % [brick.part_id, brick.color_code, " ".join(numbers)])
	out.sort()
	return out


## How many of [param a] (sorted) [param b] (sorted) lacks, each counted.
static func _missing(a: Array, b: Array) -> int:
	var left: Dictionary = {}
	for item: String in b:
		left[item] = int(left.get(item, 0)) + 1
	var count: int = 0
	for item: String in a:
		if int(left.get(item, 0)) > 0:
			left[item] = int(left[item]) - 1
		else:
			count += 1
	return count


## Each FILE section's title in [param text] but the model's own (the
## first): the line after its FILE line.
static func _section_titles(text: String) -> Array:
	var lines: PackedStringArray = text.split("\n")
	var out: Array = []
	var first: bool = true
	for n: int in lines.size() - 1:
		if not lines[n].begins_with("0 FILE "):
			continue
		if first:
			first = false
			continue
		var title: String = lines[n + 1].strip_edges()
		if title.begins_with("0 ") and not title.begins_with("0 !") \
				and not title.to_lower().begins_with("0 name:"):
			out.append(title.substr(2).strip_edges())
	return out


static func _unlike_kinds(was: Dictionary, now: Dictionary) -> String:
	var said := PackedStringArray()
	for kind: String in was:
		if int(now.get(kind, -1)) != int(was[kind]):
			said.append("%s %d -> %d" % [kind, int(was[kind]), int(now.get(kind, 0))])
	for kind: String in now:
		if not was.has(kind):
			said.append("%s new (%d)" % [kind, int(now[kind])])
	return "" if said.is_empty() else ": " + ", ".join(said.slice(0, 4)) \
		+ (" and %d more" % (said.size() - 4) if said.size() > 4 else "")


static func _floats_to_ints(read: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in read:
		out[key] = int(read[key])
	return out


static func _first_unlike(a: String, b: String) -> String:
	var la: PackedStringArray = a.split("\n")
	var lb: PackedStringArray = b.split("\n")
	for n: int in maxi(la.size(), lb.size()):
		var x: String = la[n] if n < la.size() else "(none)"
		var y: String = lb[n] if n < lb.size() else "(none)"
		if x != y:
			return "line %d: %s / %s" % [n + 1, x.left(70), y.left(70)]
	return "the same lines"


static func _keep(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
