## LDraw's new parts are in the app, and nothing it had before was lost
## (ldrawnew, APP_UX12 unit 4: 2026-10's 129 and 2026-11's 250).
##
##   godot --headless --path . --script src/dev/ldrawnew_probe.gd
##   tools/probe.sh ldrawnew_probe
##   tools/probe.sh ldrawnew_probe -- --counts=FILE    each model's counts as JSON too
##
## tests/fixtures/ldraw/2026_10_11.txt names the parts each official update
## added and the numbers each moved (tools/update_parts.py brings them in).
## In the app as a person opens it:
##
## - parts: each new part is in the catalogue, not a redirect, its geometry
##   on disk; the parts bin's search for its number lists its tile among the
##   first 6; Find (Ctrl+/, CommandPalette.parts_for) lists it; search_parts,
##   the tool a session or the Claude connector calls (Assistant._tool_answer),
##   names it on a line of its own. An alias ("=...", 4723) is found as the
##   part it names (3046). Searched whether the catalogue has it or not, so
##   the tree before the update says how many it misses.
## - moved: each moved number is LDraw's "~Moved to" stub for its new part,
##   resolves to it, and the bin lists the new part, not the stub.
## - open: the ten gallery models (ownswap's TEN) and ten sets of the OMR,
##   five of them naming a number these updates moved (918-1, 924-1, 928-1:
##   3010p918 and its two; 4002020-1: 973c01; 6919-1: s13a), opened from
##   File, Open: how many parts each places, how many the library has no part
##   for, and how many are drawn through a move. --counts=FILE writes them,
##   so a run on the tree before the update is compared with one after.
##   Each saved with no edit is its file byte for byte, moved numbers kept.
##
## Headless: nothing here is drawn. The pictures are drawn by the site's
## own drawer (api/_lot_pictures.js) and in a window (new_parts_probe).
extends SceneTree

const LIST := "res://tests/fixtures/ldraw/2026_10_11.txt"
## The ten gallery models, as ownswap_probe's TEN.
const TEN: Array = ["models/orthanc.ldr", "models/corner_shop.ldr",
	"tools/web/gallery_seeds/oak_treehouse.ldr", "tools/web/gallery_seeds/red_fox.ldr",
	"tools/web/gallery_seeds/sleeping_dragon.ldr", "tools/web/gallery_seeds/lakeside_campsite.ldr",
	"models/barn_owl.ldr", "tools/web/gallery_seeds/vintage_tractor.ldr",
	"tools/web/gallery_seeds/maintenance_robot.ldr", "tools/web/gallery_seeds/village_bakery.ldr"]
## Ten sets: five naming a moved number, one a new part (10359-1), and four
## of the library's big and small.
const SETS: Array = ["918-1", "924-1", "928-1", "4002020-1", "6919-1", "10359-1",
	"10179-1", "6080-1", "21034-1", "6990-1"]
## How far down the bin's results a part's own number may put it.
const BIN_TOP := 6

var _failures: int = 0
var _main: Node
var _library: PartLibrary
var _bin: PartsBin
var _shell: Shell
var _store: ModelStore
var _bar: ModelBar
var _world: BrickWorld
var _counts_to: String = ""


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
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--counts="):
			_counts_to = argument.trim_prefix("--counts=")
	var listed: Dictionary = _read_list()
	if (listed["new"] as Array).is_empty():
		print("ldrawnew probe: FAILED, %s names no parts" % LIST)
		quit(1)
		return
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_library = _main.get("_library")
	_bin = _main.get("_bin")
	_shell = _main.get("_shell")
	_store = _main.get("_store")
	_bar = _main.get("_bar")
	_world = _main.get("_world")
	for _n: int in 1200:
		if _library.search_ready():
			break
		await process_frame
	print("ldrawnew probe: a catalogue of %d parts, search %s" % [_library.parts.size(),
		"ready" if _library.search_ready() else "NOT ready"])
	print("\n== parts (%d new)" % (listed["new"] as Array).size())
	await _case_parts(listed["new"])
	print("\n== moved (%d numbers)" % (listed["moved"] as Array).size())
	_case_moved(listed["moved"])
	print("\n== open")
	await _case_open()
	print("")
	print("ldrawnew probe: %s" % ("every check passed" if _failures == 0
		else "%d checks FAILED" % _failures))
	_main.call("clear_model")
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## {"new": [[release, id]...], "moved": [[release, old, new]...]}
func _read_list() -> Dictionary:
	var out: Dictionary = {"new": [], "moved": []}
	var text: String = FileAccess.get_file_as_string(LIST)
	for line: String in text.split("\n", false):
		var words: PackedStringArray = line.strip_edges().split(" ", false)
		if words.is_empty() or words[0].begins_with("#"):
			continue
		if words[0] == "new" and words.size() >= 3:
			(out["new"] as Array).append([words[1], words[2]])
		elif words[0] == "moved" and words.size() >= 4:
			(out["moved"] as Array).append([words[1], words[2], words[3]])
	return out


## Each new part found by its number the three ways a person or a session
## looks one up, whether or not the catalogue has it. An alias LDraw keeps
## for old files ("=Slope Brick 45 2 x 2 Double Concave", 4723) is found as
## the part it names, the one made now (PartLibrary.current, 3046), as every
## alias is. Each failure named; the counts said per way.
func _case_parts(rows: Array) -> void:
	var assistant: Assistant = _main.get("_assistant")
	var missed: Dictionary = {"catalogue": [], "geometry": [], "bin": [], "find": [],
		"search_parts": []}
	var aliases: Array = []
	for row: Array in rows:
		var id: String = str(row[1])
		var info: PartLibrary.PartInfo = _library.parts.get(id)
		if info == null or info.is_redirect():
			(missed["catalogue"] as Array).append(id)
		elif _library._on_disk(info.mesh_hash).is_empty():
			(missed["geometry"] as Array).append(id)
		var found_as: Array = [id]
		if info != null and PartLibrary.is_stale(info) and _library.current(id) != id:
			found_as.append(_library.current(id))
			aliases.append("%s as %s" % [id, _library.current(id)])
		# The bin, as a search typed into it: its tiles in the order shown.
		_bin.show_category("All")
		_bin._search.text = id
		_bin._run_search(id)
		var shown: Array = Array(_bin.first_found(BIN_TOP))
		if not found_as.any(func(want: String) -> bool: return shown.has(want)):
			(missed["bin"] as Array).append("%s (%s)" % [id, ",".join(shown.slice(0, 3))])
		# Find: the part rows it lists under the commands.
		var rows_found: Array = Array(_shell.palette.parts_for(id))
		if not found_as.any(func(want: String) -> bool:
				return rows_found.has(CommandPalette.PART + want)):
			(missed["find"] as Array).append(id)
		# search_parts, as the connector's tools/call reaches it.
		var said: String = str(await assistant._tool_answer(
			{"name": "search_parts", "input": {"query": id, "limit": 15}}, Builder.begin("probe")))
		var named: bool = false
		for line: String in said.split("\n"):
			for want: String in found_as:
				if line.begins_with(want + ": "):
					named = true
		if not named:
			(missed["search_parts"] as Array).append(id)
	if not aliases.is_empty():
		print("  %d aliases, found as the part each names: %s" % [aliases.size(), ", ".join(aliases)])
	_bin._search.text = ""
	_bin._run_search("")
	for way: String in missed:
		var them: Array = missed[way]
		_check("%d of %d new parts by their number: %s%s" % [rows.size() - them.size(),
			rows.size(), way, (", missed " + ", ".join(them.slice(0, 10))
			+ (" and %d more" % (them.size() - 10) if them.size() > 10 else ""))
			if not them.is_empty() else ""], them.is_empty())


## Each moved number a stub for its new part, and the bin lists the new one.
func _case_moved(rows: Array) -> void:
	var wrong: Array = []
	for row: Array in rows:
		var old: String = str(row[1])
		var made: String = str(row[2])
		var stub: PartLibrary.PartInfo = _library.parts.get(old)
		if stub == null or not stub.is_redirect() or _library.resolve(old) != made \
				or _library.parts.get(made) == null:
			wrong.append("%s -> %s (%s)" % [old, _library.resolve(old),
				"no entry" if stub == null else "a redirect" if stub.is_redirect() else "not moved"])
	_check("%d of %d moved numbers resolve to the part they moved to%s" % [rows.size()
		- wrong.size(), rows.size(), (": " + "; ".join(wrong.slice(0, 10))) if not wrong.is_empty()
		else ""], wrong.is_empty())


## The lines of [param text] placing a part or sub-model ("1 ..."), each as
## written, its line ending aside; or, [param named_only], each line's
## colour and the part it names.
static func _part_lines(text: String, named_only: bool = false) -> Array:
	var out: Array = []
	for line: String in text.split("\n"):
		var kept: String = line.strip_edges()
		if not kept.begins_with("1 "):
			continue
		var words: PackedStringArray = kept.split(" ", false)
		if named_only and words.size() >= 15:
			kept = words[1] + " " + " ".join(words.slice(14))
		out.append(kept)
	return out


## Each model opened as a person opens it: its counts said, and written to
## --counts= for the comparison with the tree before.
func _case_open() -> void:
	var counts: Dictionary = {}
	var paths: Array = []
	for path: String in TEN:
		paths.append("res://" + path)
	for set_id: String in SETS:
		paths.append("res://vendor/omr/files/%s.mpd" % set_id)
	for path: String in paths:
		if not FileAccess.file_exists(path):
			_check("%s is there to open" % path, false)
			continue
		_main.call("clear_model")
		await _frames(4)
		var placed: int = await _bar.open_with_progress(path)
		for _n: int in 900:
			if not _store.laying and _store.awaited.is_empty():
				break
			await process_frame
		await _frames(4)
		var unknown: int = 0
		var no_mesh: int = 0
		var no_mesh_ids: Array = []
		# A placed part holds the number it is drawn as (ModelStore places
		# library.resolve's); the number as written stays in the file, so a
		# move is counted there: its lines naming a "~Moved to" stub.
		var moved: int = 0
		for line: String in _part_lines(FileAccess.get_file_as_string(path)):
			var words: PackedStringArray = line.split(" ", false)
			if words.size() < 15:
				continue
			var named: String = " ".join(words.slice(14)).to_lower().trim_suffix(".dat")
			var stub: PartLibrary.PartInfo = _library.parts.get(named)
			if stub != null and stub.is_redirect():
				moved += 1
		var bricks: Array = _world.bricks()
		for brick: BrickWorld.Brick in bricks:
			var info: PartLibrary.PartInfo = _library.parts.get(brick.part_id)
			if info == null:
				unknown += 1
				continue
			var shown: PartLibrary.PartInfo = _library.parts.get(_library.resolve(brick.part_id))
			if shown == null or _library._on_disk(shown.mesh_hash).is_empty():
				no_mesh += 1
				if not no_mesh_ids.has(brick.part_id) and no_mesh_ids.size() < 4:
					no_mesh_ids.append(brick.part_id)
		counts[path.get_file()] = {"placed": placed, "bricks": bricks.size(),
			"unknown": unknown, "moved": moved, "no_mesh": no_mesh}
		print("  %-28s placed %5d  bricks %5d  unknown %3d  moved %3d  no mesh %3d %s" % [
			path.get_file(), placed, bricks.size(), unknown, moved, no_mesh,
			",".join(no_mesh_ids)])
		_check("%s opened" % path.get_file(), placed > 0)
		# Saved with no edit under a name of its own, a moved number is
		# written as the file named it, not as the part it moved to. Where
		# the file's own text is kept (another program's, as the sets are),
		# each part line is the file's byte for byte and in its order. The
		# app's own file saved under another name is written whole
		# (ModelStore._kept_now keeps the bytes for the same name only): in
		# the app's order, its numbers as the app writes them (0.98500001 as
		# 0.985, -0 as 0), on the tree before as here; so there each line's
		# colour and part are held. Its title and floor lines are keep_text's.
		var name: String = "ldrawnew unedited %d" % counts.size()
		var saved_ok: bool = _store.save_as(name)
		var saved_at: String = ModelStore.saved_path(name)
		var whole: bool = path.ends_with(".ldr")
		var was: Array = _part_lines(FileAccess.get_file_as_string(path), whole)
		var now: Array = _part_lines(FileAccess.get_file_as_string(saved_at), whole)
		var in_order: bool = was == now
		var sorted_was: Array = was.duplicate()
		var sorted_now: Array = now.duplicate()
		sorted_was.sort()
		sorted_now.sort()
		var first: int = 0
		while first < mini(sorted_was.size(), sorted_now.size()) \
				and sorted_was[first] == sorted_now[first]:
			first += 1
		var same: bool = saved_ok and sorted_was == sorted_now
		_check("%s saved unedited: its %d part lines %s%s" % [path.get_file(), was.size(),
			"each its colour and part, in the app's order" if whole
			else "as the file wrote them, in its order",
			"" if same and (in_order or whole) else ", saved %s with %d, first not kept: %s -> %s"
			% [saved_ok, now.size(), sorted_was[first] if first < sorted_was.size() else "(end)",
			sorted_now[first] if first < sorted_now.size() else "(end)"]],
			same and (in_order or whole))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(saved_at))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(saved_at) + ".bwmeta")
	if not _counts_to.is_empty():
		var file: FileAccess = FileAccess.open(_counts_to, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(counts, " ", true))
			file.close()
			print("  counts written to %s" % _counts_to)
