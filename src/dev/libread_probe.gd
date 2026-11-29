## libread's probe: a made part (CustomParts.add, what a print, a sticker
## and a mould go through) added while each reader of the library runs on a
## worker, timed on the main thread, and the reader's answer beside the same
## reader's with nothing added. Run on libread and on pre261 at one moment.
##
##   godot --headless --path . --script src/dev/libread_probe.gd -- \
##     --lr-set=orthanc --lr-frames=2
##
## Readers: the open model's weigh (Main.weigh_joints), the booklet's exact
## shapes (Main._shapes_off_frame, its shapes forgotten first), Suggest
## sections (Sections.suggest), Simulate (SimulatePanel.read_mechanism),
## Tested (Tested.check on the booklet's plan) and the autosave
## (ModelStore's making, a part painted). Motion is judged where the model
## has a motion to play, else said not judged. For each: the add's ms, and
## whether a worker read the library as it was made (PartLibrary.being_read);
## the answer with the add against the answer without, by its digest. A
## reader's answer that differs, an add over 50 ms, or an add that copied
## the library's table of every part (PartLibrary.parts_copied, where a
## spare table should have taken its place: libread2) is a FAIL. Then the
## control rounds (--lr-rounds=3 of --lr-made=350 parts made with nothing
## reading): what waits to be let go drains, memory stays flat, and no
## version of the library is kept once its reader has ended (libfollow).
extends SceneTree

const SETS := {
	"orthanc": "res://models/orthanc.ldr",
	"10194-1": "res://vendor/omr/files/10194-1.mpd",
	"10176-1": "res://vendor/omr/files/10176-1.mpd",
}
const MADE_PART := """0 Zzlr Probe Plate 1 x 1 %d
0 Name: %s.dat
0 !LDRAW_ORG Unofficial_Part
0 !CATEGORY Plate
4 16 10 0 10 -10 0 10 -10 0 -10 10 0 -10
4 16 10 8 10 10 8 -10 -10 8 -10 -10 8 10
"""
const MOST_ADD_MS := 50.0

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _library: PartLibrary
var _set: String = "orthanc"
var _frames_in: int = 2
var _only: PackedStringArray = PackedStringArray()
var _made_n: int = 0
var _worst: float = 0.0
## The control rounds (_control): how many, and how many parts made in each.
var _rounds: int = 3
var _per_round: int = 350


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
		if arg.begins_with("--lr-set="):
			_set = arg.trim_prefix("--lr-set=")
		elif arg.begins_with("--lr-frames="):
			_frames_in = int(arg.trim_prefix("--lr-frames="))
		elif arg.begins_with("--lr-only="):
			_only = arg.trim_prefix("--lr-only=").split(",", false)
		elif arg.begins_with("--lr-rounds="):
			_rounds = int(arg.trim_prefix("--lr-rounds="))
		elif arg.begins_with("--lr-made="):
			_per_round = int(arg.trim_prefix("--lr-made="))
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_library = _world.library
	_store.keeps = true
	print("versions of the library in this tree: %s" % str(_library.has_method("live")))
	var placed: int = int(_main.call("_open", ProjectSettings.globalize_path(SETS.get(_set, _set))))
	playback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_check("%s opens (%d parts)" % [_set, placed], placed > 0 and await _settled())
	if placed <= 0:
		_end()
		return
	var before: int = _library.parts.size()
	var calm: Array = []
	for n: int in 3:
		calm.append(snappedf(_add_made()[0], 0.1))
	print("  a made part added with no reader out: %s ms" % str(calm))
	for reader: String in ["weigh", "shapes", "sections", "simulate", "tested", "motion", "autosave",
			"control"]:
		if not _only.is_empty() and not _only.has(reader):
			continue
		await _settled()
		print("")
		print("%s:" % reader)
		await call("_" + reader)
	print("")
	print("  the longest add while a reader was out: %.1f ms" % _worst)
	# However the adds found the parts table (lent or not, a spare ready or
	# not), the library holds every part it held and every part made.
	var missing: Array = []
	for n: int in range(1, _made_n + 1):
		if not _library.parts.has("zzlrmade%d" % n):
			missing.append("zzlrmade%d" % n)
	_check("the library holds its %d parts and the %d made (%d; missing %s)" % [before, _made_n,
		_library.parts.size(), str(missing)], missing.is_empty() and _library.parts.size() == before + _made_n)
	_end()


func _end() -> void:
	print("")
	print("libread probe: %s" % ("%d FAILED" % _failures if _failures > 0 else "0 FAIL"))
	quit(1 if _failures > 0 else 0)


func _settled(within_ms: int = 300000) -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		if not _world.is_being_laid() and _store.awaited.is_empty() and _store.written() \
				and not bool(_main.get("_weighing")) and not _library.being_read():
			await _frames(10)
			return true
	return false


## One made part added now, timed: [ms, a worker reading the library then,
## its problem, how many times it copied the parts table whole (-1 where the
## library does not count it: pre261), whether a spare table was ready].
func _add_made() -> Array:
	_made_n += 1
	var id: String = "zzlrmade%d" % _made_n
	var reading: bool = _library.being_read()
	var counted: Variant = _library.get("parts_copied")
	# null on pre261, which has no spare: bool(null) is no constructor.
	var spare: bool = _library.get("_spare_ready") == true
	var began: int = Time.get_ticks_usec()
	var added: Dictionary = CustomParts.add(_library, MADE_PART % [_made_n, id], id, false)
	var ms: float = (Time.get_ticks_usec() - began) / 1000.0
	var copied: int = int(_library.get("parts_copied")) - int(counted) if counted != null else -1
	return [ms, reading, str(added.get("problem", "")), copied, spare]


## [param begin] called (a coroutine, which sets box["done"] and box["out"]),
## twice: once alone, once with a part made [member _frames_in] frames in.
## Its answers (made by [param digest] from box["out"]) must be the same.
func _judge(reader: String, begin: Callable, digest: Callable, within_ms: int = 600000) -> void:
	var alone: Dictionary = {"done": false, "out": null}
	begin.call(alone)
	if not await _done(alone, within_ms):
		_check("%s: answers alone within %d s" % [reader, within_ms / 1000], false)
		return
	var plain: String = str(digest.call(alone["out"]))
	await _frames(10)
	var meanwhile: Dictionary = {"done": false, "out": null}
	begin.call(meanwhile)
	# A reader that begins later than its call (the autosave's making) says
	# when it has: box["ready"].
	while not bool(meanwhile.get("ready", true)) and not bool(meanwhile["done"]):
		await process_frame
	await _frames(_frames_in)
	var out_then: bool = not bool(meanwhile["done"])
	var row: Array = _add_made()
	var took: Array = [row[0]]
	if not await _done(meanwhile, within_ms):
		_check("%s: answers with a part made meanwhile within %d s" % [reader, within_ms / 1000], false)
		return
	var with_add: String = str(digest.call(meanwhile["out"]))
	if out_then:
		_worst = maxf(_worst, float(took[0]))
	print("    the add: %.1f ms, the reader still out then: %s, a worker reading the library then: %s%s"
		% [float(took[0]), str(out_then), str(row[1]),
		"" if str(row[2]).is_empty() else ", problem: " + str(row[2])])
	print("    answer alone:        %s" % plain.left(300))
	print("    answer with the add: %s" % with_add.left(300))
	print("    digests: %s / %s" % [plain.md5_text(), with_add.md5_text()])
	if plain != with_add:
		var at: int = 0
		while at < mini(plain.length(), with_add.length()) and plain[at] == with_add[at]:
			at += 1
		print("    they part at %d:\n      alone: %s\n      with:  %s" % [at,
			plain.substr(maxi(0, at - 60), 200).c_escape(), with_add.substr(maxi(0, at - 60), 200).c_escape()])
	_check("%s: was still out when the part was made" % reader, out_then)
	_check("%s: the part made meanwhile took %.1f ms (under %.0f)" % [reader, float(took[0]), MOST_ADD_MS],
		float(took[0]) < MOST_ADD_MS)
	if int(row[3]) >= 0:
		print("    a spare parts table ready then: %s" % str(row[4]))
		_check("%s: the part made meanwhile copied no table of every part" % reader, int(row[3]) == 0)
	_check("%s: its answer is the same with a part made meanwhile" % reader, plain == with_add)


func _done(box: Dictionary, within_ms: int) -> bool:
	var began: int = Time.get_ticks_msec()
	while not bool(box["done"]) and Time.get_ticks_msec() - began < within_ms:
		await process_frame
	return bool(box["done"])


# --- the readers ---------------------------------------------------------------

func _weigh() -> void:
	await _judge("weigh", func(box: Dictionary) -> void:
		box["out"] = await _main.call("weigh_joints")
		box["done"] = true,
	func(report: Variant) -> Variant:
		if report == null:
			return "null"
		var risks: Array = []
		for risk: Stability.Risk in report.risks:
			risks.append([risk.brick_id, risk.kind, snappedf(risk.margin, 0.0001),
				snappedf(risk.carrying_grams, 0.001), risk.studs])
		return [snappedf(report.total_grams, 0.001), report.joints, risks])


func _shapes() -> void:
	var ids: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		ids[brick.part_id] = true
	await _judge("shapes", func(box: Dictionary) -> void:
		Exact._shapes_lock.lock()
		Exact._shapes.clear()
		Exact._shapes_lock.unlock()
		await _main.call("_shapes_off_frame")
		box["out"] = ids.keys()
		box["done"] = true,
	func(parts: Variant) -> Variant:
		var known: Array = []
		for id: Variant in parts:
			if Exact.known(_library, str(id)):
				known.append([str(id), Exact.shape_for(_library, str(id)) != null])
		known.sort()
		return [known.size(), known])


func _sections() -> void:
	var shell: Node = _main.get("_shell")
	var sections: Sections = shell.get("sections").get("sections")
	await _judge("sections", func(box: Dictionary) -> void:
		box["out"] = await sections.suggest(Working.Job.new())
		box["done"] = true,
	func(made: Variant) -> Variant:
		var out: Array = []
		for one: Variant in made:
			var ids: Array = Array(one.get("ids"))
			ids.sort()
			out.append([one.get("name"), ids])
		return out)


func _simulate() -> void:
	var panel: Node = _main.get("_simulate")
	if panel == null:
		_check("simulate: the Simulate panel is made", false)
		return
	await _judge("simulate", func(box: Dictionary) -> void:
		box["out"] = await panel.call("read_mechanism")
		box["done"] = true,
	func(sim: Variant) -> Variant:
		if sim == null:
			return "null"
		var names: Array = (sim.get("names") as Dictionary).keys()
		names.sort()
		return [sim.get("driver"), str(sim.get("base_said")), names, str(sim.get("keys_of"))])


func _tested() -> void:
	var steps: Array[Instructions.Step] = Instructions.plan(_world, _library, _store.scenery.duplicate(),
		{}, true)
	await _judge("tested", func(box: Dictionary) -> void:
		box["out"] = await Tested.check(_world, _builder.lattice, _library, steps, _store.scenery,
			Working.Job.new())
		box["done"] = true,
	func(found: Variant) -> Variant:
		# Its answer without "ms", how long the test took: that differs run
		# to run at any load, and so did every pair until 2026-11-28, on
		# pre261 too. A part made meanwhile is not in the model tested, so
		# the rest is the same.
		if not found is Dictionary:
			return "null"
		var answer: Dictionary = (found as Dictionary).duplicate()
		answer.erase("ms")
		return var_to_str(answer))


func _motion() -> void:
	# A played motion's pace (MotionPlayer.pace_off_frame) wants a model with
	# a link that moves, and a person playing it: motion_probe drives it.
	print("  ----  Motion not judged here: %s has no motion to play (motion_probe runs it)" % _set)


func _autosave() -> void:
	var standing: Array = _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))
	if standing.is_empty():
		_check("autosave: a part to paint", false)
		return
	var brick: BrickWorld.Brick = standing[standing.size() / 3]
	var first: int = brick.color_code
	var other: int = 4 if first != 4 else 1
	await _judge("autosave", func(box: Dictionary) -> void:
		box["ready"] = false
		_builder.paint_brick(brick.id, other)
		_main.call("_on_model_edited")
		while not bool(_store.get("_autosaving")):
			await process_frame
		box["ready"] = true
		while bool(_store.get("_autosaving")) or not _store.written():
			await process_frame
		box["out"] = FileAccess.get_file_as_bytes(ModelStore.autosave())
		_builder.paint_brick(brick.id, first)
		_main.call("_on_model_edited")
		while not bool(_store.get("_autosaving")):
			await process_frame
		while bool(_store.get("_autosaving")) or not _store.written():
			await process_frame
		box["done"] = true,
	func(bytes: Variant) -> Variant:
		return [(bytes as PackedByteArray).size(), Marshalls.raw_to_base64(bytes).md5_text()])


# --- the control rounds -------------------------------------------------------

## After every reader has been out and ended: parts made with nothing
## reading, [member _rounds] rounds of [member _per_round], the app left idle
## after each until its search index is made again. Each make lets go of the
## index (forget_search), let go of in frames once nothing else holds it.
## What waits to be let go must drain to 0 or 1, memory must not climb round
## on round, and no version of the library may be kept once its reader has
## ended: a kept version holding an index stopped the whole queue, ~23 MB an
## index (librev N1: 2, 3, 4 waiting and +132 MB over 1,050 parts made).
func _control() -> void:
	await _frames(60)
	# A drag's reading ahead taken once the index is made, so the version it
	# reads holds that index: the first make lets go of it, and a version kept
	# past its reader holds it in the queue. Before the index is made, the
	# version holds none, and nothing waits behind it (librev's 1 in 4).
	var drag: Node = _main.get("_grab_drag")
	var read_held: bool = await _index_settled()
	if drag != null:
		drag.call("read_again")
		var began: int = Time.get_ticks_msec()
		while not bool(drag.call("is_ready")) and Time.get_ticks_msec() - began < 30000:
			await process_frame
		read_held = read_held and bool(drag.call("is_ready"))
	_check("control: a drag's reading ahead taken with the index made (%s)"
		% ("read" if drag != null else "no drag"), read_held)
	await _frames(30)
	var start: int = OS.get_static_memory_usage()
	var levels: Array = []
	var settled_waiting: Array = []
	var nodes_before: Dictionary = {}
	_node_ids(root, nodes_before)
	for round: int in _rounds:
		var most: int = 0
		for n: int in _per_round:
			_add_made()
			most = maxi(most, _waiting())
			if n % 3 == 2:
				await process_frame
		var made_mb: float = (OS.get_static_memory_usage() - start) / 1048576.0
		var made_again: bool = await _index_settled()
		var level: float = (OS.get_static_memory_usage() - start) / 1048576.0
		levels.append(level)
		settled_waiting.append(_waiting())
		print("    round %d, %d made with nothing reading: %d indexes waiting to be let go once idle (most %d meanwhile); the index made again: %s; memory %+.1f MB from the first round's start (%+.1f once made, before idle; %d objects, %d nodes, %d resources, %d parts)"
			% [round + 1, _per_round, _waiting(), most, str(made_again), level, made_mb,
				int(Performance.get_monitor(Performance.OBJECT_COUNT)),
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), _library.parts.size()])
		var going: Array = _library.get("_letting_go")
		var head: Variant = going[0] if not going.is_empty() else null
		var nodes_now: Dictionary = {}
		_node_ids(root, nodes_now)
		if not nodes_before.is_empty() and nodes_now.size() - nodes_before.size() > 200:
			print("    nodes new this round, by where: %s" % str(_new_nodes_by_parent(nodes_before, nodes_now)))
		nodes_before = nodes_now
		var kept: Array = _kept_versions(head)
		print("    versions of the library kept once their readers ended: %d %s" % [kept.size(), str(kept)])
		if head != null:
			# Its holders: the queue and the count's own (get_reference_count).
			print("    the first waiting is held %d times (the queue and the count are 2 of them)"
				% (head as RefCounted).get_reference_count())
	for round: int in _rounds:
		_check("control %d: indexes waiting to be let go once idle: %d (0 or 1)" % [round + 1,
			int(settled_waiting[round])], int(settled_waiting[round]) <= 1)
	if not levels.is_empty():
		# The median round's growth: a kept index grows every round, where the
		# app builds ~2,500 nodes of its HUD and parts bin once (~170 MB), a
		# while after it is first left idle, on pre261 as here, whatever is
		# made (libfollow d3, d4: "nodes new this round" names them).
		var steps: Array = []
		var from: float = 0.0
		for level: float in levels:
			steps.append(level - from)
			from = level
		steps.sort()
		var climb: float = float(steps[steps.size() / 2])
		_check("control: memory flat round on round (%s MB; the median round %+.1f MB, under %.0f, an index ~23)"
			% [str(levels.map(func(mb: float) -> float: return snappedf(mb, 0.1))), climb, MOST_CLIMB_MB],
			climb < MOST_CLIMB_MB)
	var left: Array = _kept_versions(null)
	_check("control: no version of the library kept past its reader (%d: %s)" % [left.size(), str(left)],
		left.is_empty())


const MOST_CLIMB_MB := 8.0


func _waiting() -> int:
	var going: Variant = _library.get("_letting_go")
	return (going as Array).size() if going is Array else -1


## Idle until the search index is made again and what waits to be let go has
## drained, or 30 s: whether the index is made.
func _index_settled() -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 30000:
		await process_frame
		if _library.search_ready() and _waiting() <= 0:
			break
	await _frames(30)
	return _library.search_ready()


## Every place in the tree of nodes (a node's members, and theirs, three
## deep) holding a version of the library ([member PartLibrary._live] set):
## the node's path and script, then each member's name and script; marked
## where it holds [param head], an index waiting to be let go.
func _kept_versions(head: Variant) -> Array:
	var out: Array = []
	_walk_node(root, out, head, {})
	return out


func _walk_node(node: Node, out: Array, head: Variant, seen: Dictionary) -> void:
	_walk_value(node, "%s%s" % [str(node.get_path()), _script_of(node)], out, head, seen, 0)
	for child: Node in node.get_children():
		_walk_node(child, out, head, seen)


func _walk_value(value: Variant, path: String, out: Array, head: Variant, seen: Dictionary,
		depth: int) -> void:
	if value is PartLibrary:
		var version: PartLibrary = value
		if version._live != null:
			out.append(path + (" (holds the first waiting index)"
				if head != null and is_same(version._search_index, head) else ""))
		return
	if depth > 4:
		return
	if value is Object:
		if not is_instance_valid(value) or value is Resource or (value is Node and depth > 0):
			return
		var id: int = (value as Object).get_instance_id()
		if seen.has(id):
			return
		seen[id] = true
		for property: Dictionary in (value as Object).get_property_list():
			if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
				continue
			var held: Variant = (value as Object).get(str(property["name"]))
			_walk_value(held, "%s.%s%s" % [path, str(property["name"]), _script_of(held)], out, head,
				seen, depth + 1)
	elif value is Array:
		for n: int in mini((value as Array).size(), 64):
			_walk_value(value[n], "%s[%d]" % [path, n], out, head, seen, depth + 1)
	elif value is Dictionary:
		var n: int = 0
		for key: Variant in value:
			if n >= 64:
				break
			n += 1
			_walk_value(value[key], "%s[%s]" % [path, str(key).left(24)], out, head, seen, depth + 1)


## Every node under [param node], its instance id to its path.
func _node_ids(node: Node, into: Dictionary) -> void:
	into[node.get_instance_id()] = node
	for child: Node in node.get_children(true):
		_node_ids(child, into)


## The nodes in [param now] and not in [param before], counted by the
## nearest parent that was there before (its path and script): the six with most.
func _new_nodes_by_parent(before: Dictionary, now: Dictionary) -> Array:
	var counts: Dictionary = {}
	for id: int in now:
		if before.has(id):
			continue
		var at: Node = now[id]
		while at != null and not before.has(at.get_instance_id()):
			at = at.get_parent()
		var where: String = "%s%s" % [str(at.get_path()), _script_of(at)] if at != null else "(none)"
		counts[where] = int(counts.get(where, 0)) + 1
	var rows: Array = []
	for where: String in counts:
		rows.append([int(counts[where]), where])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return rows.slice(0, 6)


func _script_of(value: Variant) -> String:
	if not value is Object or not is_instance_valid(value) or value is PartLibrary:
		return ""
	var script: Variant = (value as Object).get_script()
	return " (%s)" % (script as Script).resource_path.get_file() if script is Script else ""
