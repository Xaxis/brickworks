## snrev: a fresh review's attacks on splitname (a copy a section split keeps
## its own name through Save and Open).
##
##   godot --headless --path . --script src/dev/snrev_probe.gd
##
## splitname writes a copy built in its parent's steps whose definition goes
## by another name than its path ("courtyard 1++", Assemblies.file_frames)
## after IN lines, not as a section placed by a BUILT line
## (LdrModel.built_sections). Here, on each model, beside pre261 run alike:
## - sections made over MCP (suggest_sections, make_sections), then saved
##   as Save saves it: as made; with a section out (break_out_section); after
##   Undo of that; after a sub-model split among sections renamed; with one
##   part of a split piece painted; with one part of a copy of a sub-model
##   placed twice painted, so it truly differs; and after Undo of the sections;
## - each saved text opened again: every sub-model by its name, as many of
##   each; every part in its colour and place; saved again byte for byte; and
##   opened a third time, its names the same (no "+" grows);
## - the models: the castle (its steps its own by one step edit), and the
##   sets of SNREV_MODELS as their files have them ("file") and as the app's
##   own made so by one step edit ("own");
## - files saved by live (SNREV_LIVE=DIR, DIR/<model>.ldr and .kinds, as
##   splitname_probe's SPLITNAME_OUT keeps them): opened, saved, opened,
##   saved, opened: the names live read back, no more "+";
## - files saved by older builds and plain MPDs (SNREV_OLD=DIR, every .ldr
##   and .mpd in it): opened, saved, opened, saved; and with sections made;
## - wholekeep's BUILT file (wings built in the model's steps, a BUILT line
##   each) with one wing painted, and the same with each wing built in one
##   step: which sections and IN lines each writes, and the names back.
## SNREV_OUT=DIR keeps every save (<case>.1.ldr, .2.ldr). SNREV_ONLY=a case's
## first word runs those alone.
extends "res://src/dev/splitname_probe.gd"

const MODELS: Array[String] = ["castle", "31025-1", "10179-1", "21016-1", "42093-1", "7140-1",
	"60067-1", "5540-1"]
## The sets given an "own" round as well (10179-1 is long: its file round only).
const OWN_TOO: Array[String] = ["31025-1", "21016-1", "42093-1", "7140-1", "60067-1", "5540-1"]

## wholekeep's BUILT file, each wing built a course of each in turn.
const BUILT_TWO := """0 FILE wk_built.ldr
0 Built house
0 Name: wk_built.ldr
0 Author: Brickworks
0 !BRICKWORKS AUTHORED_STEPS
0 // the app's own file, its wings built a course of each in turn
1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
1 15 0 -24 0 1 0 0 0 1 0 0 0 1 3068b.dat
0 // the first wing
0 !BRICKWORKS BUILT 0=0 1=2
1 16 -100 -24 0 1 0 0 0 1 0 0 0 1 wing.ldr
0 STEP
0 // the second wing
0 !BRICKWORKS BUILT 0=1 1=3
0 !BRICKWORKS COPY 2
1 16 180 -24 0 1 0 0 0 1 0 0 0 1 wing.ldr
0 STEP
0 STEP
1 7 -40 0 -60 1 0 0 0 1 0 0 0 1 3005.dat
1 7 -20 0 -60 1 0 0 0 1 0 0 0 1 3005.dat
1 14 30 -24 0 1 0 0 0 1 0 0 0 1 3062b.dat
0 NOFILE
0 FILE wing.ldr
0 Wing
0 Name: wing.ldr
0 Author: Brickworks
0 // a wing: a plate and its engine
1 2 0 0 0 1 0 0 0 1 0 0 0 1 3020.dat
0 STEP
0 // its engine, under the plate
0 !BRICKWORKS BUILT 0=1
1 16 0 8 0 1 0 0 0 1 0 0 0 1 engine.ldr
0 NOFILE
0 FILE engine.ldr
0 Engine
0 Name: engine.ldr
0 Author: Brickworks
1 0 0 0 0 1 0 0 0 1 0 0 0 1 3062b.dat
1 71 0 24 0 1 0 0 0 1 0 0 0 1 3005.dat
0 NOFILE
"""

## The same house whose two wings are each built in one of its steps: a
## plate and a brick, no engine.
const BUILT_ONE := """0 FILE wk_one.ldr
0 One-step house
0 Name: wk_one.ldr
0 Author: Brickworks
0 !BRICKWORKS AUTHORED_STEPS
1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
0 // the first wing
0 !BRICKWORKS BUILT 0=0
1 16 -100 -24 0 1 0 0 0 1 0 0 0 1 wing.ldr
1 15 0 -24 0 1 0 0 0 1 0 0 0 1 3068b.dat
0 STEP
0 // the second wing
0 !BRICKWORKS BUILT 0=1
0 !BRICKWORKS COPY 2
1 16 180 -24 0 1 0 0 0 1 0 0 0 1 wing.ldr
1 14 30 -24 0 1 0 0 0 1 0 0 0 1 3062b.dat
0 STEP
1 7 -40 0 -60 1 0 0 0 1 0 0 0 1 3005.dat
0 NOFILE
0 FILE wing.ldr
0 Wing
0 Name: wing.ldr
0 Author: Brickworks
1 2 0 0 0 1 0 0 0 1 0 0 0 1 3020.dat
1 71 0 -24 0 1 0 0 0 1 0 0 0 1 3005.dat
0 NOFILE
"""

var _out: String = ""
var _summary: Array = []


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
	_out = OS.get_environment("SNREV_OUT")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	var only: String = OS.get_environment("SNREV_ONLY")
	var wanted := func(word: String) -> bool: return only.is_empty() or only.split(",").has(word)
	if wanted.call("built"):
		await _built("built_two", BUILT_TWO)
		await _built("built_one", BUILT_ONE)
	var live: String = OS.get_environment("SNREV_LIVE")
	if not live.is_empty() and wanted.call("live"):
		for model: String in ["castle", "21016-1", "31025-1", "42093-1", "10179-1"]:
			await _from_live(model, live)
	var old: String = OS.get_environment("SNREV_OLD")
	if not old.is_empty() and wanted.call("old"):
		var names: PackedStringArray = DirAccess.get_files_at(old)
		names.sort()
		for name: String in names:
			if name.get_extension() in ["ldr", "mpd"]:
				await _old(old.path_join(name))
	var models: Array = Array(OS.get_environment("SNREV_MODELS").split(",", false))
	if models.is_empty():
		models = MODELS
	for model: String in models:
		if wanted.call(model):
			await _model(model, "own" if model == "castle" else "file")
			if OWN_TOO.has(model):
				await _model(model, "own")
	print("\nsnrev summary:")
	for line: String in _summary:
		print("  " + line)
	if _failures == 0:
		print("snrev probe: all checks passed")
	else:
		print("snrev probe: %d checks failed" % _failures)
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## [param model] as [param form] ("file", or "own": the app's own, its steps
## made its own by one step edit), its sections made, and each case saved
## from it; then each save opened again.
func _model(model: String, form: String) -> void:
	var label: String = "%s.%s" % [model, form]
	print("\n%s" % label)
	var text: String = _text_of(model)
	if text.is_empty():
		_check("%s: its file is here" % label, false)
		return
	if form == "own" and model != "castle":
		text = _as_own(text)
	await _open(text, model)
	if form == "own":
		var said: String = await _say("edit_steps", {"op": "next", "bricks": [_middle_part()]})
		await _frames(2)
		var parented: int = _world.unit_steps.values().filter(func(step: int) -> bool:
			return step == AuthorSteps.IN_PARENT).size()
		print("  ....steps its own (%s), %d copies built in its steps" % [said.get_slice("\n", 0)
			.left(60), parented])
	var depth0: int = _builder.history_depth()
	var cases: Array = []           ## [case, saved, kinds, parts]
	cases.append(["unedited", _store.to_text(model, true), _by_kind(_by_path()), _parts_now()])
	var suggested: String = await _say("suggest_sections", {})
	var made: String = await _say("make_sections", {})
	await _frames(4)
	var made_ok: bool = made.begins_with("Made") or made.contains("Made ")
	var tree: Dictionary = _by_path()
	var kinds: Dictionary = _by_kind(tree)
	var split: Array = _split_kinds(kinds)
	var parented_now: int = _world.unit_steps.values().filter(func(step: int) -> bool:
		return step == AuthorSteps.IN_PARENT).size()
	print("  ....sections: %s / %s; %d sub-models, %d split (%s), %d copies built in steps" % [
		suggested.get_slice("\n", 0).left(50), made.get_slice("\n", 0).left(40),
		kinds.size() - 1, split.size(), ", ".join(split.slice(0, 4)), parented_now])
	if made_ok:
		var depth1: int = _builder.history_depth()
		var parts1: Array = _parts_now()
		cases.append(["sections", _store.to_text(model, true), kinds, parts1])
		# A section out: the one holding a split piece, else the first.
		var section: String = _section_holding(tree, split)
		if not section.is_empty():
			var out: String = await _say("break_out_section", {"section": section})
			await _frames(4)
			print("  ....%s out: %s" % [section, out.left(80)])
			if not _world.broken_out.is_empty():
				cases.append(["out", _store.to_text(model, true), kinds, parts1])
				_builder.undo()
				await _frames(4)
				cases.append(["out_undone", _store.to_text(model, true), _by_kind(_by_path()),
					_parts_now()])
			await _back_to(depth1)
		# A sub-model split among sections renamed: every copy of it.
		var piece: String = _piece_of(tree, split)
		if not piece.is_empty():
			var renamed: String = _assemblies.rename(piece, "snrev renamed")
			await _frames(4)
			print("  ....renamed %s: %s" % [piece, renamed])
			cases.append(["renamed", _store.to_text(model, true), _by_kind(_by_path()),
				_parts_now()])
			await _back_to(depth1)
			# One part of that piece painted: it truly differs from the others.
			if await _paint_in(piece):
				cases.append(["piece_painted", _store.to_text(model, true), _by_kind(_by_path()),
					_parts_now()])
			await _back_to(depth1)
		# One part of a second copy of a sub-model placed twice or more.
		var second: String = _second_copy(_by_path())
		if not second.is_empty():
			var parented: bool = int(_world.unit_steps.get(second, -1)) == AuthorSteps.IN_PARENT
			if await _paint_in(second):
				print("  ....painted a part of %s (%s)" % [second, "built in its parent's steps"
					if parented else "its own steps"])
				cases.append(["copy_painted", _store.to_text(model, true), _by_kind(_by_path()),
					_parts_now()])
			await _back_to(depth1)
		# Every edit undone, the sections too.
		await _back_to(depth0)
		cases.append(["sections_undone", _store.to_text(model, true), _by_kind(_by_path()),
			_parts_now()])
		_check("%s: sections undone, saved as before them (%s)" % [label,
			_first_unlike(str(cases[0][1]), str(cases[-1][1]))], cases[0][1] == cases[-1][1])
		_check("%s: a section out saved as with none out" % label, cases.size() < 4
			or cases[2][0] != "out" or cases[1][1] == cases[2][1])
		_check("%s: the section out undone saved as before it" % label, cases.size() < 4
			or cases[3][0] != "out_undone" or cases[1][1] == cases[3][1])
	for one: Array in cases:
		await _cycle("%s.%s" % [label, one[0]], model, one[1], one[2], one[3])


## Live's save of [param model] from [param dir], opened under the names live
## read it back with, then saved, opened, saved and opened.
func _from_live(model: String, dir: String) -> void:
	var label: String = "live.%s" % model
	print("\n%s" % label)
	var text: String = FileAccess.get_file_as_string(dir.path_join(model + ".ldr"))
	var theirs: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(model
		+ ".kinds")))
	if not _check("%s: live's file and names are here" % label, not text.is_empty()
			and theirs is Dictionary):
		return
	await _open(text, model)
	var kinds: Dictionary = _by_kind(_by_path())
	_check("%s: opens under the names live read back%s" % [label, _unlike_kinds(
		_floats_to_ints(theirs), kinds)], kinds == _floats_to_ints(theirs))
	await _cycle(label, model, _store.to_text(model, true), kinds, _parts_now())


## A file an older build saved, or a plain MPD: opened, saved, opened, saved;
## and with sections made.
func _old(file: String) -> void:
	var name: String = file.get_file().get_basename()
	var label: String = "old.%s" % file.get_file()
	print("\n%s" % label)
	var text: String = FileAccess.get_file_as_string(file)
	await _open(text, name)
	await _cycle(label, name, _store.to_text(name, true), _by_kind(_by_path()), _parts_now())
	await _open(text, name)
	var made: String = await _say("make_sections", {})
	await _frames(4)
	if made.begins_with("Made") or made.contains("Made "):
		var kinds: Dictionary = _by_kind(_by_path())
		print("  ....sections made (%s), %d split" % [made.get_slice("\n", 0).left(40),
			_split_kinds(kinds).size()])
		await _cycle(label + ".sections", name, _store.to_text(name, true), kinds, _parts_now())
	else:
		print("  ....no sections made (%s)" % made.get_slice("\n", 0).left(60))


## wholekeep's BUILT file, a part of its second wing painted: which sections
## and IN lines the save writes, and the names it opens with.
func _built(label: String, text: String) -> void:
	print("\n%s" % label)
	await _open(text, label)
	await _cycle(label + ".none", label, _store.to_text(label, true), _by_kind(_by_path()),
		_parts_now())
	await _open(text, label)
	var second: String = ""
	for path: String in _by_path():
		if path.begins_with("Wing#2") and not path.contains("/"):
			second = path
	if not _check("%s: its second wing is Wing#2 (%s)" % [label, ", ".join(_by_path().keys())],
			not second.is_empty()):
		return
	if await _paint_in(second):
		var saved: String = _store.to_text(label, true)
		# Painted, the second wing is not its first copy part for part: the
		# save writes it as a definition of its own, "Wing 2", a BUILT section
		# beside its Wing (splitname3), and the file opens with it so.
		var own: Dictionary = {second: "Wing 2"}
		if label == "built_one":
			# Each wing built in one step, a BUILT section: the painted one, a
			# definition of its own ("Wing 2"), is still a section beside its
			# Wing, so every LDraw reader sees two wings, and no IN line is
			# written where the file had none (splitname2; snrev F1).
			_check("%s.wing2_painted: the painted wing still a section, titled \"Wing 2\" (%s)" % [
				label, _counted(saved)], _section_titles(saved).has("Wing 2")
				and not saved.contains(LdrModel.IN_META))
		await _cycle(label + ".wing2_painted", label, saved, _kinds_as_own(_by_path(), own),
			_parts_now(), own)


## [param saved] as Save wrote the model whose names were [param kinds] and
## parts [param parts]: opened again with the same names, parts and places;
## saved again byte for byte; opened a third time with the same names. Its
## sections, IN and BUILT lines counted. [param own]: each copy the save
## writes as a definition of its own (path -> its name, "Wing#2" -> "Wing 2",
## splitname3: a copy of a BUILT section not its first copy part for part or
## step for step), each to be a section of that title placed after a BUILT
## line; [param kinds] then names it so ([method _kinds_as_own]).
func _cycle(label: String, title: String, saved: String, kinds: Dictionary, parts: Array,
		own: Dictionary = {}) -> void:
	var counts: String = _counted(saved)
	var titles: Array = _section_titles(saved)
	var named: Dictionary = {}
	for kind: String in kinds:
		for segment: String in kind.split("/", false):
			named[segment] = true
	for path: String in own:
		_check("%s: %s written as a definition of its own, a section titled \"%s\" after a BUILT line (%s)" % [
			label, path, own[path], counts], _built_section(saved, str(own[path])))
	var made := RegEx.create_from_string("^(.*) [0-9]+\\+*$")
	var nobody: Array = titles.filter(func(one: String) -> bool:
		var found: RegExMatch = made.search(one)
		return not named.has(one) and found != null and named.has(found.get_string(1)))
	_check("%s: saved (%s), no section titled with a name no copy goes by%s" % [label, counts,
		"" if nobody.is_empty() else ": " + ", ".join(nobody.slice(0, 4))], nobody.is_empty())
	await _open(saved, title)
	var now: Dictionary = _by_kind(_by_path())
	var ok_names: bool = _check("%s: opened, every sub-model by its name, as many of each (%d)%s" % [
		label, now.size() - 1, _unlike_kinds(kinds, now)], now == kinds)
	var back: Array = _parts_now()
	var lost: int = _missing(parts, back)
	var more: int = _missing(back, parts)
	var ok_parts: bool = _check("%s: ...every part in its colour and place (%d; %d not back, %d new)" % [
		label, parts.size(), lost, more], lost == 0 and more == 0)
	var twice: String = _store.to_text(title, true)
	var ok_bytes: bool = _check("%s: ...saved again, byte for byte (%d bytes%s)" % [label,
		saved.length(), "" if twice == saved else ", " + _first_unlike(saved, twice)], twice == saved)
	await _open(twice, title)
	var third: Dictionary = _by_kind(_by_path())
	var ok_third: bool = _check("%s: ...opened a third time, the same names%s" % [label,
		_unlike_kinds(now, third)], third == now)
	_summary.append("%-44s %s names %s parts %s bytes %s third %s" % [label, counts,
		"ok" if ok_names else "FAIL", "ok" if ok_parts else "FAIL(%d/%d)" % [lost, more],
		"ok" if ok_bytes else "FAIL", "ok" if ok_third else "FAIL"])
	if not _out.is_empty():
		_keep(_out.path_join(label + ".1.ldr"), saved)
		_keep(_out.path_join(label + ".2.ldr"), twice)
		_keep(_out.path_join(label + ".kinds"), JSON.stringify(kinds, "", true))
		_keep(_out.path_join(label + ".back.kinds"), JSON.stringify(now, "", true))


## [param tree] ([method _by_path]) by kind ([method _by_kind]) as the file
## the save writes names it, each copy of [param own] a definition of its own:
## "Wing#2" -> "Wing 2" makes its parts "Wing 2" and its engine's "Wing 2/Engine".
static func _kinds_as_own(tree: Dictionary, own: Dictionary) -> Dictionary:
	var renamed: Dictionary = {}
	for path: String in tree:
		var now: String = path
		for copy: String in own:
			if path == copy or path.begins_with(copy + "/"):
				now = str(own[copy]) + "#1" + path.substr(copy.length())
		renamed[now] = int(renamed.get(now, 0)) + int(tree[path])
	return _by_kind(renamed)


## Whether [param saved] has a section titled [param title] placed after a
## BUILT line (BUILT_META, a COPY line between allowed): built in its parent's
## steps as its own section, as LDCad, LDView, LPub and Studio read it.
static func _built_section(saved: String, title: String) -> bool:
	var lines: PackedStringArray = saved.split("\n")
	var file: String = ""
	for n: int in lines.size() - 1:
		if lines[n].begins_with("0 FILE ") and lines[n + 1].strip_edges() == "0 " + title:
			file = lines[n].substr(7).strip_edges().to_lower()
	if file.is_empty():
		return false
	var placed: int = 0
	for n: int in lines.size():
		var words: PackedStringArray = lines[n].strip_edges().split(" ", false)
		if words.size() < 15 or words[0] != "1" or " ".join(words.slice(14)).to_lower() != file:
			continue
		var above: int = n - 1
		while above >= 0 and lines[above].begins_with(LdrModel.COPY_META):
			above -= 1
		if above < 0 or not lines[above].begins_with(LdrModel.BUILT_META):
			return false
		placed += 1
	return placed > 0


## "F sections, I IN lines, B BUILT lines, + titles with a +".
static func _counted(text: String) -> String:
	var files: int = 0
	var ins: int = 0
	var built: int = 0
	for line: String in text.split("\n"):
		if line.begins_with("0 FILE "):
			files += 1
		elif line.begins_with(LdrModel.IN_META):
			ins += 1
		elif line.begins_with(LdrModel.BUILT_META):
			built += 1
	var plus: int = _section_titles(text).filter(func(one: String) -> bool:
		return one.ends_with("+")).size()
	return "%dF %dIN %dB %d+" % [files, ins, built, plus]


## The top section holding a piece of a split sub-model, else the first
## sub-assembly at the top.
func _section_holding(tree: Dictionary, split: Array) -> String:
	var first: String = ""
	var paths: Array = tree.keys()
	paths.sort()
	for path: String in paths:
		if path.is_empty():
			continue
		var top: String = Assemblies.segments(path)[0]
		if first.is_empty():
			first = top
		if path.count("/") >= 1 and split.has(Assemblies.definition(Assemblies.leaf(path))):
			return top
	return first


## A path of a piece of a split sub-model: the smallest, so not its master.
func _piece_of(tree: Dictionary, split: Array) -> String:
	var best: String = ""
	for path: String in tree:
		if path.count("/") >= 1 and split.has(Assemblies.definition(Assemblies.leaf(path))):
			if best.is_empty() or int(tree[path]) < int(tree[best]):
				best = path
	return best


## The second copy (by name) of a sub-model placed two or more times with as
## many parts each: one built in its parent's steps first.
func _second_copy(tree: Dictionary) -> String:
	var by_def: Dictionary = {}
	for path: String in tree:
		if path.is_empty():
			continue
		var kind: String = "/".join(Array(Assemblies.segments(path)).map(func(segment: String) -> String:
			return Assemblies.definition(segment)))
		(by_def.get_or_add(kind, []) as Array).append(path)
	var found: String = ""
	for kind: String in by_def:
		var paths: Array = by_def[kind]
		if paths.size() < 2:
			continue
		paths.sort()
		if int(tree[paths[0]]) != int(tree[paths[1]]):
			continue
		var parented: bool = int(_world.unit_steps.get(paths[1], -1)) == AuthorSteps.IN_PARENT
		if parented:
			return paths[1]
		if found.is_empty():
			found = paths[1]
	return found


## One part directly in [param path] painted, as Paint mode paints it.
func _paint_in(path: String) -> bool:
	for brick: BrickWorld.Brick in _world.bricks():
		if Assemblies.path_of(brick) == path and not _store.scenery.has(brick.id):
			var painted: bool = _builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
			await _frames(4)
			return painted
	return false
