## restep: the app's own shipped models given saved steps that put no part in
## the air, by moving their lines, never writing them again (stepkeep2,
## 2026-11-22).
##
## Since stepkeep2 a file the app saved opens in the steps its 0 STEP lines
## say. The castle's were an older planner's, and 48 of its parts went down
## in the air; the gallery's potted cactus 1, its sports car 25. Plan steps
## and Save fix them, but write the file whole: its sub-models built in the
## model's steps as IN lines, its comment gone, 6,170 lines changed. Here
## each file stays itself: the same FILE sections, the same lines byte for
## byte, every comment and meta. Only where a part line stands among its
## own section's 0 STEP lines changes, and the STEP lines with it. Each part
## (or a sub-model's placing line, the copy it puts on) the steps test puts
## down in the air goes later in its own section: to the first later step
## that puts down a part it is joined to (Tested's studs and joints), or
## one step later where none is, until none is in the air:
## the model's placements as units, each sub-model's parts in its own file,
## as an LDraw booklet builds them. A sub-model's part held by nothing later
## in its own file but by what another placement of the model puts down
## moves its sub-model's placing line instead, to the step after that one,
## so its steps come after what holds it (a tower built on the wall under
## it). One nothing later holds is left where it was: only building it in
## another section's steps (a flattening) could hold it, and how many is
## said. Placing lines moved for nothing are put back.
##
## The steps test is the share's (SharedPages.pages_for, then Tested.check's
## steps), read here part by part. For each file: the parts in the air and
## hidden before and after, each line moved, a check that every other line
## is the file's (the same lines in each section, only the STEP lines and
## the order changed); then the file written, opened as File > Open opens
## it: its steps its own, the steps read the ones measured, the share's
## steps test saying the same count, and saved unedited byte for byte.
##
##   RESTEP_OUT=DIR godot --headless --path . --script src/dev/restep_probe.gd
##   RESTEP_FILES=res://a.ldr,res://b.ldr  those, not the three
##   RESTEP_STANDS=1  first, each section that hangs past where its joint
##                    lets go waits for the step that ties it ([method _stand_up]),
##                    and the share's Tested must say it stands at every step
extends SceneTree

const FILES: Array = ["res://models/castle.ldr", "res://tools/web/gallery_seeds/potted_cactus.ldr",
	"res://tools/web/gallery_seeds/sports_car.ldr"]
const COPY_META := "0 !BRICKWORKS COPY"
## The most passes: each part moves only later, so it settles well before.
const PASSES := 60

var _failures: int = 0
var _main: Node
var _store: ModelStore
var _world: BrickWorld
var _library: PartLibrary
var _bar: ModelBar


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	for _n: int in 30:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_store = _main.get("_store")
	_world = _main.get("_world")
	_library = _world.library
	_bar = _main.get("_bar")
	_store.keeps = true
	var out: String = OS.get_environment("RESTEP_OUT")
	if out.is_empty():
		out = "user://restep"
	DirAccess.make_dir_recursive_absolute(out)
	var files: Array = Array(OS.get_environment("RESTEP_FILES").split(",", false))
	for path: String in (files if not files.is_empty() else FILES):
		await _restep(path, out.path_join(path.get_file()))
	print("")
	print("every file's steps put no part in the air, by moves alone" if _failures == 0
		else "%d FAILURE(S)" % _failures)
	quit(1 if _failures else 0)


# -- one file ------------------------------------------------------------------------


func _restep(path: String, into: String) -> void:
	print("\n== %s" % path)
	var text: String = FileAccess.get_file_as_string(path)
	var file := Restepped.new(text)
	var first: Dictionary = await _measure(text)
	var shared: Array = await _shared_count(text)
	_check("%s: measured as the share measures it (%d in the air, %d hidden; the share says %d, %d)"
		% [path, first["floats"].size(), first["hidden"].size(), shared[0], shared[1]],
		first["floats"].size() == shared[0] and first["hidden"].size() == shared[1])
	var now: Dictionary = first
	var stands: bool = OS.get_environment("RESTEP_STANDS") == "1"
	if stands:
		now = await _stand_up(file)
	var left: Dictionary = {}           # line -> why it stays where it was
	var passes: int = 0
	while passes < PASSES:
		var moving: Dictionary = {}
		for float_at: Array in now["floats"]:
			var found: Array = _line_of(now, int(float_at[0]), int(float_at[1]), file)
			var line: int = int(found[0])
			if line < 0 or not file.block.has(line):
				_check("%s: step %d's part in the air read back to its line" % [path, float_at[0]], false)
				continue
			if left.has(line):
				continue
			# A placing line may go to a step after the model's last: one of
			# its own, after what holds it.
			if int(found[1]) == -2:
				left[line] = true
				continue
			moving[line] = maxi(int(moving.get(line, 0)), int(found[1]))
		if moving.is_empty():
			break
		for line: int in moving:
			file.later(line, int(moving[line]))
		passes += 1
		now = await _measure(file.text())
		print("  pass %d: %d lines moved, now %d in the air, %d hidden" % [passes, moving.size(),
			now["floats"].size(), now["hidden"].size()])
	# What only a flattening could hold, back where the file had it; and
	# each placing line moved for nothing back too, one at a time, kept back
	# where no more parts go in the air.
	for line: int in left:
		file.back(line)
	now = await _measure(file.text())
	for line: int in file.moved():
		if not file.places(line):
			continue
		var to: int = int(file.block[line])
		file.back(line)
		var without: Dictionary = await _measure(file.text())
		if without["floats"].size() <= now["floats"].size() and without["hidden"].size() <= now["hidden"].size():
			now = without
			print("  back: line %d (%s), moved for nothing" % [line + 1, file.lines[line].strip_edges()])
		else:
			file.block[line] = to
	now = await _unhide(path, file, now)
	var made: String = file.text()
	now = await _measure(made)
	print("  %d passes; %d lines moved, %d STEP lines before, %d after" % [passes,
		file.moved().size(), text.count("\n0 STEP"), made.count("\n0 STEP")])
	for line: int in file.moved():
		print("    line %d (%s) from step %d of %s to %d" % [line + 1, file.lines[line].strip_edges().get_slice(" ", 14),
			file.was[line] + 1, file.section_name(line), int(file.block[line]) + 1])
	# Left once nothing more moves. Each still in the air is held in its own
	# file only by parts in the air with it, and they by another section's
	# parts: a sub-model built in the hand, as a booklet's callout is, that
	# rests on another sub-model. No order of its own file's steps holds
	# them; only building them in the steps of the model that puts both on
	# (a flattening) could. Each is said with what holds it.
	var aloft: Dictionary = {}          # id -> its depth, for every part in the air
	var line_of_id: Dictionary = {}     # id -> its line at that depth
	for float_at: Array in now["floats"]:
		var depth: int = _depth_of(now, int(float_at[0]), int(float_at[1]))
		for id: int in _thing_of(now, int(float_at[0]), int(float_at[1])):
			aloft[id] = depth
			line_of_id[id] = _at_depth(now, id, depth, file)
	var outside: Dictionary = {}        # id -> held by another section's part
	var own: Dictionary = {}            # id -> the parts in the air of its section it is joined to
	var unheld: int = 0                 # held in its own file by a part not in the air
	for id: int in aloft:
		own[id] = []
		var at: int = int(line_of_id[id])
		for other: Variant in (now["near"] as Dictionary).get(id, {}):
			var by: int = _at_depth(now, int(other), int(aloft[id]), file)
			if at < 0 or by < 0 or not file.block.has(by) or file.section_of[by] != file.section_of[at]:
				outside[id] = true
			elif aloft.has(int(other)):
				(own[id] as Array).append(int(other))
			else:
				unheld += 1
	# Each part in the air with what it is joined to in its own file, and
	# whether that reaches another section's part.
	var cut_off: int = 0
	for id: int in aloft:
		var seen: Dictionary = {id: true}
		var queue: Array = [id]
		var reaches: bool = false
		while not queue.is_empty() and not reaches:
			var here: int = queue.pop_back()
			reaches = outside.has(here)
			for next: int in own[here]:
				if not seen.has(next):
					seen[next] = true
					queue.append(next)
		cut_off += 0 if reaches else 1
	for float_at: Array in now["floats"]:
		var thing: PackedInt64Array = _thing_of(now, int(float_at[0]), int(float_at[1]))
		var part_line: int = int(line_of_id[int(float_at[1])])
		print("    in the air: step %d, %s; held by %s" % [int(float_at[0]),
			("line %d (%s, %s)" % [part_line + 1, file.lines[part_line].strip_edges(), file.section_name(part_line)])
			if part_line >= 0 else "its line not read back", _held_by(now, thing, file)])
	_check("%s: in the air %d (was %d), each held in its own file only by parts in the air with it (%d by one not), they by another section's (%d not): only a flattening could hold them (%d passes of %d); hidden %d (was %d)"
		% [path, now["floats"].size(), first["floats"].size(), unheld, cut_off, passes, PASSES,
		now["hidden"].size(), first["hidden"].size()], passes < PASSES and unheld == 0 and cut_off == 0
		and now["floats"].size() <= first["floats"].size() and now["hidden"].size() <= first["hidden"].size())
	_check("%s: no part hidden behind what is built before it (%d; was %d)" % [path,
		now["hidden"].size(), first["hidden"].size()], (now["hidden"] as Array).is_empty())
	var others: Array = Restepped.other_changes(text, made)
	_check("%s: every other line the file's, in its section (%d changed: %s)" % [path, others.size(),
		others.slice(0, 3)], others.is_empty())
	if stands:
		var tested: Dictionary = (await SharedPages.attach_tested(made, _library, _store))["tested"]
		var stand: Dictionary = (tested.get("tests", {}) as Dictionary).get("stands", {})
		_check("%s: the share's Tested says it stands at every step (%s); Tested: %s" % [path,
			stand.get("why", "not tested"), Tested.words(tested) if tested.has("tests") else "not tested"],
			bool(stand.get("ok", false)))
	var written: FileAccess = FileAccess.open(into, FileAccess.WRITE)
	written.store_string(made)
	written.close()
	await _reopened(path, into, made, now)


## A section that hangs past where its joint lets go at some steps, until a
## later step ties it to the rest (RESTEP_STANDS): the barn owl's side
## sections hung from a 2 x 2 by one 1 x 1's stud through its steps 43 to 52,
## 35 to 45 g, until plates at its steps 52 and 53 tied them in. Each such
## joint's section, as it stands at the last step it gives, has the parts
## put on it from the first step it gives to that last one moved on to the
## step after, which ties it: it goes on whole, with its tie, as a booklet
## puts a section on when it is ready. Nothing else is joined to those parts
## but through the section, so nothing else waits for them. A joint whose two
## parts are joined another way too (no section comes away there alone) is
## left, said. Moved only later, in its own section's steps; a round more
## while a move leaves another joint giving, each joint tried once. The
## measure of [param file] as it is left.
func _stand_up(file: Restepped) -> Dictionary:
	var tried: Dictionary = {}          # "beyond:held" -> true
	var measured: Dictionary = await _measure(file.text(), false, true)
	for round: int in 12:
		var gives: Array = measured["gives"]
		if gives.is_empty():
			print("  stands: every step stands")
			break
		# Each joint: the first and last steps it gives at, its section at the last.
		var joints: Dictionary = {}
		var order: Array = []
		for one: Array in gives:
			var key: String = "%d:%d" % [int(one[1]), int(one[2])]
			if not joints.has(key):
				joints[key] = {"first": int(one[0]), "last": int(one[0]), "past": one[3],
					"beyond": int(one[1]), "held": int(one[2])}
				order.append(key)
			else:
				joints[key]["last"] = int(one[0])
				joints[key]["past"] = one[3]
		var moved: int = 0
		for key: String in order:
			if tried.has(key):
				continue
			tried[key] = true
			var joint: Dictionary = joints[key]
			var past: PackedInt64Array = joint["past"]
			var beyond_line: int = _at_depth(measured, int(joint["beyond"]), 0, file)
			var held_line: int = _at_depth(measured, int(joint["held"]), 0, file)
			var said: String = "joint of line %d (%s) and line %d (%s), giving at steps %d to %d, %d parts past it" % [
				beyond_line + 1, file.lines[beyond_line].strip_edges() if beyond_line >= 0 else "?",
				held_line + 1, file.lines[held_line].strip_edges() if held_line >= 0 else "?",
				int(joint["first"]), int(joint["last"]), past.size()]
			if past.is_empty():
				print("  stands: %s: joined another way too, left" % said)
				continue
			var from: int = _block_of_step(measured, int(joint["first"]), file)
			var upto: int = _block_of_step(measured, int(joint["last"]), file)
			var to: int = _block_of_step(measured, int(joint["last"]) + 1, file)
			if from < 0 or upto < 0 or to <= upto:
				print("  stands: %s: no later step ties it (%d, %d, %d), left" % [said, from, upto, to])
				continue
			var lines: Array = []
			for id: int in past:
				var line: int = _at_depth(measured, id, 0, file)
				if line >= 0 and file.block.has(line) and int(file.block[line]) >= from \
						and int(file.block[line]) <= upto:
					lines.append(line)
			lines.sort()
			for line: int in lines:
				file.later(line, to)
			moved += lines.size()
			print("  stands: %s: %d of its lines to step %d, with what ties it: %s" % [said, lines.size(), to + 1,
				", ".join(lines.map(func(n: int) -> String: return str(n + 1)))])
			# One joint a round: what moved changes every later step's weighing.
			break
		if moved == 0:
			break
		measured = await _measure(file.text(), false, true)
		print("  stands round %d: %d lines moved, now %d joints give, %d in the air, %d hidden" % [round + 1,
			moved, (measured["gives"] as Array).size(), (measured["floats"] as Array).size(),
			(measured["hidden"] as Array).size()])
	for one: Array in (measured["gives"] as Array).slice(0, 12):
		var line: int = _at_depth(measured, int(one[1]), 0, file)
		print("    still gives: step %d, line %d (%s), %d past it" % [int(one[0]), line + 1,
			file.lines[line].strip_edges() if line >= 0 else "?", (one[3] as PackedInt64Array).size()])
	return measured


## The block (its section's step, from 0) the model's step [param number]
## puts its parts down in, as the file has them now; -1 for none.
static func _block_of_step(measured: Dictionary, number: int, file: Restepped) -> int:
	for entry: Array in (measured["took"] as Dictionary).get(number, []):
		for id: int in (entry[1] as PackedInt64Array):
			var line: int = _at_depth(measured, id, 0, file)
			if line >= 0 and file.block.has(line):
				return int(file.block[line])
	return -1


## Each part (or copy) the steps test finds hidden behind what its section
## built before it (Tested's Sight: no tenth of it in sight from any side,
## the model turned over too) moved earlier in its own section, to the latest
## step before its own where it is in sight and not in the air, found by
## halves: a part comes into sight only earlier, and goes in the air only
## earlier. Kept only where no more parts are in the air or hidden for it.
## The castle's two floor plates of its steps 341 and 342 went down inside
## walls already built, so the castle was never Tested (keepfix). The
## measure of [param file] as it is left.
func _unhide(path: String, file: Restepped, now: Dictionary) -> Dictionary:
	var asked: Dictionary = {}          # line -> true, each tried once
	while true:
		# The lines [param now] read, as the text it measured maps them.
		file.text()
		var line: int = -1
		var number: int = -1
		var hidden_id: int = 0
		for hidden_at: Array in now["hidden"]:
			var at: int = _hidden_line(now, int(hidden_at[0]), int(hidden_at[1]), file)
			if not asked.has(at):
				line = at
				number = int(hidden_at[0])
				hidden_id = int(hidden_at[1])
				break
		if line < 0 and number < 0:
			break
		asked[line] = true
		if line < 0 or not file.block.has(line) or int(file.block[line]) == 0:
			print("  hidden: step %d, its line %s, left" % [number,
				"not read back" if line < 0 else "in its section's first step"])
			continue
		var own: int = int(file.block[line])
		var lo: int = 0
		var hi: int = own - 1
		var best: int = -1
		var best_measure: Dictionary = {}
		while lo <= hi:
			var mid: int = (lo + hi) / 2
			file.block[line] = mid
			var tried: Dictionary = await _measure(file.text())
			var flags: Array = _flags_of(tried, line, file)
			if bool(flags[0]):
				hi = mid - 1
				continue
			lo = mid + 1
			if not bool(flags[1]) and (tried["floats"] as Array).size() <= (now["floats"] as Array).size() \
					and (tried["hidden"] as Array).size() < (now["hidden"] as Array).size():
				best = mid
				best_measure = tried
		if best < 0:
			file.block[line] = own
			var grouped: Dictionary = await _unhide_with_holders(line, own, number, hidden_id, now, file)
			if not grouped.is_empty():
				now = grouped
				continue
			print("  hidden: line %d (%s, %s step %d), in sight in no earlier step where it is held"
				% [line + 1, file.lines[line].strip_edges(), file.section_name(line), own + 1])
			continue
		file.block[line] = best
		now = best_measure
		print("  hidden: line %d (%s, %s) from step %d to %d, in sight there; now %d in the air, %d hidden"
			% [line + 1, file.lines[line].strip_edges(), file.section_name(line), own + 1, best + 1,
			(now["floats"] as Array).size(), (now["hidden"] as Array).size()])
	# The measure of the file as written now (the text the lines map to).
	return await _measure(file.text())


## The most lines moved with a hidden one (a figure is eleven), so a part
## never drags a wall's worth of the model with it.
const WITH_HOLDERS := 16


## A hidden part that no earlier step shows where it is held, because what
## holds it went down after the walls round it (the corner shop's shopkeeper:
## the head on a torso put in the shop after its walls; reds14): moved earlier
## together with what it rests on in its own section (the planner's reading,
## as step_support_probe judges a step: Node2.boxed and the studs that carry
## it), down to what is already there by the step tried, to the latest
## earlier step where none of them is hidden or in the air and fewer are
## hidden overall. Never by Tested's near alone: it does not join a head to
## its torso, so a head went down floating ten steps before its body, which
## the steps test let pass as a sub-assembly built in the hand. Tried a step at
## a time from the one before its own. The measure of [param file] as it is
## left, {} when no step does and nothing moved.
func _unhide_with_holders(line: int, own: int, number: int, id: int, now: Dictionary,
		file: Restepped) -> Dictionary:
	var depth: int = _depth_of(now, number, id)
	var section: int = file.section_of[line]
	# What rests on what is the model's shape, the same whatever the steps:
	# read once, by line, from a measure of the file as it stands.
	var shaped: Dictionary = await _measure(file.text(), true)
	var line_of: Dictionary = {}        # id in [shaped] -> its line in this section
	for other: Variant in shaped["origin"]:
		var at: int = _at_depth(shaped, int(other), depth, file)
		if at >= 0 and file.block.has(at) and file.section_of[at] == section:
			line_of[int(other)] = at
	var rests_on: Dictionary = {}       # line -> the lines it rests on
	for other: int in line_of:
		var under: Array = []
		for below: int in (shaped["needs"] as Dictionary).get(other, PackedInt64Array()):
			if line_of.has(below):
				under.append(int(line_of[below]))
		rests_on[int(line_of[other])] = under
	for to: int in range(own - 1, -1, -1):
		# The hidden part and everything under it, through what each rests
		# on, put down after [param to].
		var group: Dictionary = {line: true}
		var queue: Array = [line]
		while not queue.is_empty() and group.size() <= WITH_HOLDERS:
			var here: int = queue.pop_back()
			for at: int in rests_on.get(here, []):
				if not group.has(at) and int(file.block[at]) > to:
					group[at] = true
					queue.append(at)
		if group.size() > WITH_HOLDERS:
			return {}
		var was: Dictionary = {}
		for at: int in group:
			was[at] = int(file.block[at])
			file.block[at] = to
		var tried: Dictionary = await _measure(file.text())
		var ok: bool = (tried["floats"] as Array).size() <= (now["floats"] as Array).size() \
			and (tried["hidden"] as Array).size() < (now["hidden"] as Array).size()
		for at: int in group:
			var flags: Array = _flags_of(tried, at, file)
			ok = ok and not bool(flags[0]) and not bool(flags[1])
		if ok:
			print("  hidden: line %d (%s, %s) from step %d to %d with %d it rests on, in sight there; now %d in the air, %d hidden"
				% [line + 1, file.lines[line].strip_edges(), file.section_name(line), own + 1, to + 1,
				group.size() - 1, (tried["floats"] as Array).size(), (tried["hidden"] as Array).size()])
			return tried
		for at: int in was:
			file.block[at] = was[at]
	return {}


## The line of the file placing what step [param number] hid, whose first
## part is [param id]: in the section whose steps put it down. -1 for none.
func _hidden_line(measured: Dictionary, number: int, id: int, file: Restepped) -> int:
	for entry: Array in measured["took"].get(number, []):
		if not (entry[1] as PackedInt64Array).has(id):
			continue
		var section: String = entry[0]
		var depth: int = 0 if section.is_empty() else section.split("/").size()
		return _at_depth(measured, id, depth, file)
	return -1


## Whether what file line [param line] places is [hidden, in the air] in
## [param measured] (a measure of [param file]'s text as last written).
static func _flags_of(measured: Dictionary, line: int, file: Restepped) -> Array:
	var out: Array = [false, false]
	for n: int in 2:
		for entry: Array in measured["hidden" if n == 0 else "floats"]:
			for id: int in _thing_of(measured, int(entry[0]), int(entry[1])):
				var lines: PackedStringArray = str(measured["origin"].get(id, "")).split("/")
				for depth: int in lines.size():
					if _at_depth(measured, id, depth, file) == line:
						out[n] = true
	return out


## Opened as File > Open opens it: its steps its own (BrickWorld.steps_own),
## the steps read the ones measured, part for part; the share's steps test
## the same count; saved unedited, byte for byte.
func _reopened(path: String, into: String, made: String, measured: Dictionary) -> void:
	_main.call("clear_model")
	await _frames(4)
	# Opened from the app's own folder, as a model saved there opens: an
	# unedited Save writes its own file there as it was read (kbkeep3).
	var called: String = ModelStore._title_of(LdrModel.parse(made, into.get_file()), into.get_file())
	_forget(called)
	var own: FileAccess = FileAccess.open(ModelStore.saved_path(called), FileAccess.WRITE)
	own.store_string(made)
	own.close()
	var placed: int = await _bar.open_with_progress(ModelStore.saved_path(called))
	_bar.opened.emit(placed)
	await _frames(10)
	var opened: Array = []
	for step: Instructions.Step in Instructions.plan(_world, _library, _store.scenery, {}, true):
		opened.append(_origins(step, func(id: int) -> String:
			var brick: BrickWorld.Brick = _world.get_brick(id)
			return brick.origin if brick != null else "?"))
	var same: int = 0
	for n: int in mini(opened.size(), (measured["plan"] as Array).size()):
		same += 1 if opened[n] == measured["plan"][n] else 0
	# An author's steps (AUTHORED_STEPS: the shop, the owl) open as the
	# author's, never as the app's own saved ones (steps_own), and are kept.
	var authored: bool = made.contains(LdrModel.AUTHORED_META)
	_check("%s: opened, its steps its own (%s), %d of %d steps the ones measured (%d)"
		% [path, "the author's" if authored else str(_world.steps_own), same, opened.size(),
		(measured["plan"] as Array).size()],
		(_world.steps_own or authored) and same == opened.size() and opened.size() == (measured["plan"] as Array).size())
	var shared: Array = await _shared_count(made)
	_check("%s: the share's steps test, %d in the air, %d hidden" % [path, shared[0], shared[1]],
		shared[0] == (measured["floats"] as Array).size())
	# Saved as Save saves it, to its own file.
	called = _store.title
	_store.save_as(called)
	var again: String = FileAccess.get_file_as_string(ModelStore.saved_path(called))
	var a: PackedStringArray = made.split("\n")
	var b: PackedStringArray = again.split("\n")
	var first: int = -1
	for n: int in maxi(a.size(), b.size()):
		if n >= a.size() or n >= b.size() or a[n] != b[n]:
			first = n
			break
	_check("%s: saved unedited as %s, byte for byte (%d bytes, %d saved%s)" % [path, called, made.length(),
		again.length(), "" if first < 0 else "; line %d: %s | %s" % [first + 1,
		a[first] if first < a.size() else "(none)", b[first] if first < b.size() else "(none)"]],
		again == made)
	_forget(called)
	_main.call("clear_model")
	await _frames(4)


# -- the steps test, part by part ---------------------------------------------------


## [param text] put down as a share puts it (SharedPages.pages_for), its steps
## planned and built as the steps test builds them (Tested.check): {"floats",
## "hidden": [step number, id], "origin": id -> the lines placing it
## (Placement.origin), "took": step number -> [[section, ids]...], "plan":
## each step's origins, "gives": with [param with_stands], every joint past
## where it lets go at each step ([method _weigh_step])}.
func _measure(text: String, with_needs: bool = false, with_stands: bool = false) -> Dictionary:
	var model: LdrModel = LdrModel.parse(text, "model")
	var world := BrickWorld.new()
	world.library = _library
	world.hold_drawing()
	var authored: bool = model.steps_are_kept()
	var known: Array = []
	for item: Variant in model.flatten(_library.parts):
		var placement: LdrModel.Placement = item
		if not authored:
			placement.step = -1
		placement.part_id = ModelStore.studio_part(placement.part_id, _library)
		if placement.mirrored:
			Assemblies.unmirror(placement, _library)
		ModelStore.as_moved(placement, _library)
		if _library.parts.has(placement.part_id):
			known.append(placement)
	var pairs: Array = []
	for placement: LdrModel.Placement in known:
		pairs.append([placement.part_id, placement.transform])
	var up := Vector3(0.0, ModelStore._lift_from(_store.lowest_of(pairs),
		model.author.strip_edges() != "Brickworks"), 0.0)
	if authored:
		world.unit_steps = model.unit_steps.duplicate()
	world.steps_own = model.steps_are_saved()
	var origin: Dictionary = {}
	for placement: LdrModel.Placement in known:
		var at: Transform3D = placement.transform
		at.origin += up
		var id: int = world.add_brick(placement.part_id, placement.color_code, at)
		if id == 0:
			continue
		var brick: BrickWorld.Brick = world.get_brick(id)
		brick.group = placement.group
		brick.unit = placement.unit
		brick.step = placement.step
		origin[id] = placement.origin
	var job := Working.Job.new()
	var steps: Array[Instructions.Step] = await Instructions.plan_paced(world, _library, {}, {},
		job, AuthorSteps.any(world))
	var lattice := BrickLattice.new()
	lattice.keeps_columns = false
	var bricks: Array = []
	var by_id: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if mesh != null:
			lattice.occupy_boxes(brick.id, _store.builder.boxes_for(mesh, brick.transform))
			bricks.append(brick)
			by_id[brick.id] = brick
	var holding: Dictionary = {}
	await Tested.holds_into(holding, bricks, lattice, _library, job)
	var test := Tested.Steps.new(by_id, holding, _library)
	var took: Dictionary = {}
	var plan: Array = []
	# The build so far weighed after each step as Tested.check weighs it
	# (RESTEP_STANDS): every joint past where it lets go, not only the first.
	var weighing: Tested.Weighing = Tested.Weighing.new(_library, lattice, holding["contacts"], by_id,
		holding["links"]) if with_stands else null
	var gives: Array = []
	for step: Instructions.Step in steps:
		plan.append(_origins(step, func(id: int) -> String: return str(origin.get(id, "?"))))
		var things: Array = test.things_of(step)
		if things.is_empty():
			continue
		var section: String = step.authored_in if step.authored_step >= 0 else ""
		if not took.has(step.number):
			took[step.number] = []
		for thing: PackedInt64Array in things:
			(took[step.number] as Array).append([section, thing])
		var new_ids: Array[int] = test.take(step, things)
		if weighing != null and not step.in_callout():
			_weigh_step(weighing, new_ids, step.number, gives)
	test.finish()
	# What each part rests on, as the planner reads it and step_support_probe
	# judges a step by (Node2.boxed, and the parts whose studs carry it): a
	# figure's head rests on its torso, which Tested's near does not join.
	var needs: Dictionary = {}
	if with_needs:
		var nodes: Array[Instructions.Node2] = Instructions._survey(world, _library, {})
		Instructions._find_supports(nodes, world, _library)
		Instructions._find_joints(nodes, world, _library)
		Instructions._tidy_needs(nodes)
		for node: Instructions.Node2 in nodes:
			needs[node.id] = PackedInt64Array(node.boxed)
		for node: Instructions.Node2 in nodes:
			for other: int in node.carries:
				if needs.has(other):
					var mine: PackedInt64Array = needs[other]
					mine.append(node.id)
					needs[other] = mine
		# And what is right under its foot by the parts' boxes, which neither
		# reading joins for a figure: a head on its torso, a torso on its
		# hips. Moved to step 1 on neither, a head stood alone in the air in
		# the first step, which the steps test takes as standing wherever it is.
		var boxes: Dictionary = {}
		for brick: BrickWorld.Brick in bricks:
			boxes[brick.id] = brick.transform * _library.mesh_for(brick.part_id).bounds
		for id: int in boxes:
			var box: AABB = boxes[id]
			var foot: AABB = box.grow(-1.0)
			var mine: PackedInt64Array = needs.get(id, PackedInt64Array())
			for other: int in boxes:
				var under: AABB = boxes[other]
				# The world's y is up: under it, its top within a stud's height
				# of this one's foot (a head sits over its torso's neck stud),
				# never above this one's top (hair round a head holds nothing
				# up), and its own foot below this one's.
				if other != id and under.end.y <= box.end.y \
						and under.end.y >= box.position.y - 4.0 and under.position.y < box.position.y - 1.0 \
						and under.position.x < foot.end.x and under.end.x > foot.position.x \
						and under.position.z < foot.end.z and under.end.z > foot.position.z \
						and not mine.has(other):
					mine.append(other)
			needs[id] = mine
	world.queue_free()
	return {"floats": test.floating, "hidden": test.hidden, "origin": origin, "took": took,
		"plan": plan, "near": holding["near"], "needs": needs, "gives": gives}


## [param ids] put on at step [param number] and the build so far weighed, as
## Tested._weighed weighs it, each joint past where it lets go added to
## [param gives] as [step number, the part past it, the part it is held by,
## every part past it]: what is joined to that part, as the build stands,
## other than through that joint (empty where the two are joined another way
## too, so nothing would come away there alone).
static func _weigh_step(weighing: Tested.Weighing, ids: Array[int], number: int, gives: Array) -> void:
	if ids.is_empty():
		return
	var report: Dictionary = weighing.add(ids)
	if report["empty"]:
		return
	var joints: Array = report["joints"]
	if float(report["margin"]) < 0.0:
		var settled: Dictionary = weighing.settle()
		joints = [] if settled["gave"] == null else [settled["gave"]]
		if not bool((settled["fell"] as Dictionary)["rests"]) and joints.is_empty():
			gives.append([number, 0, 0, PackedInt64Array()])
	for one: Balance.JointLoad in joints:
		if one.moment > one.ultimate:
			gives.append([number, one.beyond, one.held_by, _past(weighing, one.beyond, one.held_by)])


## The parts put on so far joined to [param beyond] other than through its
## joint with [param held_by]; empty where they reach [param held_by] anyway.
static func _past(weighing: Tested.Weighing, beyond: int, held_by: int) -> PackedInt64Array:
	var seen: Dictionary = {beyond: true}
	var queue: Array = [beyond]
	while not queue.is_empty():
		var here: int = queue.pop_back()
		for other: int in (weighing._adjacent.get(here, []) as Array):
			if seen.has(other) or not weighing.placed.has(other):
				continue
			if other == held_by:
				if here == beyond:
					continue
				return PackedInt64Array()
			seen[other] = true
			queue.append(other)
	return PackedInt64Array(seen.keys())


## The line in the file of what step [param number] put down in the air
## whose first part is [param id], and the step of its section it goes to:
## [line, step]. Its line is that section's placing it (the part's own, or
## the copy's); its step the first later one that puts down a part it is
## joined to (Tested's near), or the next where none is. [-1, -1] for none.
func _line_of(measured: Dictionary, number: int, id: int, file: Restepped) -> Array:
	for entry: Array in measured["took"].get(number, []):
		var thing: PackedInt64Array = entry[1]
		if not thing.has(id):
			continue
		var section: String = entry[0]
		var depth: int = 0 if section.is_empty() else section.split("/").size()
		var line: int = _at_depth(measured, id, depth, file)
		if line < 0 or not file.block.has(line):
			return [-1, -1]
		var to: int = _joined_after(measured, thing, depth, line, file)
		if to >= 0:
			return [line, to]
		# Held by nothing later in its own file: where what holds it is put
		# down by another of the model's placements, its sub-model is placed
		# a step after that one, its own steps after what holds it.
		if depth >= 1:
			var unit: int = _at_depth(measured, id, 0, file)
			if unit >= 0 and file.block.has(unit):
				var after: int = -1
				for part: int in thing:
					for other: Variant in (measured["near"] as Dictionary).get(part, {}):
						var by: int = _at_depth(measured, int(other), 0, file)
						if thing.has(int(other)) or by < 0 or by == unit or not file.block.has(by):
							continue
						var step: int = int(file.block[by]) + 1
						if step > int(file.block[unit]) and (after < 0 or step < after):
							after = step
				if after >= 0:
					return [unit, after]
		return [line, -2]
	return [-1, -1]


## What step [param number] put down that holds [param id] (a thing).
static func _thing_of(measured: Dictionary, number: int, id: int) -> PackedInt64Array:
	for entry: Array in measured["took"].get(number, []):
		if (entry[1] as PackedInt64Array).has(id):
			return entry[1]
	return PackedInt64Array([id])


## How deep the section is whose steps put [param id] down at [param number].
static func _depth_of(measured: Dictionary, number: int, id: int) -> int:
	for entry: Array in measured["took"].get(number, []):
		if (entry[1] as PackedInt64Array).has(id):
			var section: String = entry[0]
			return 0 if section.is_empty() else section.split("/").size()
	return 0


## What [param thing] is joined to (Tested's near), by the line placing each
## in the model's own steps and the line in its own file: "line 71
## (east_curtain_wall.ldr, step 37) line 2719 (3010.dat, west_curtain_wall.ldr
## step 5)".
static func _held_by(measured: Dictionary, thing: PackedInt64Array, file: Restepped) -> String:
	var said: PackedStringArray = PackedStringArray()
	for part: int in thing:
		for other: Variant in (measured["near"] as Dictionary).get(part, {}):
			if thing.has(int(other)):
				continue
			var lines: PackedStringArray = str(measured["origin"].get(int(other), "")).split("/")
			var where: PackedStringArray = PackedStringArray()
			for depth: int in lines.size():
				var at: int = _at_depth(measured, int(other), depth, file)
				if at >= 0:
					where.append("line %d (%s, %s step %d)" % [at + 1, file.lines[at].strip_edges().get_slice(" ", 14),
						file.section_name(at), int(file.block.get(at, -1)) + 1])
			var one: String = " / ".join(where)
			if not said.has(one):
				said.append(one)
	return "nothing" if said.is_empty() else "; ".join(said)


## The first step after [param line]'s, in its own section, that puts down a
## part [param thing] is joined to (Tested's near), or -1 for none.
static func _joined_after(measured: Dictionary, thing: PackedInt64Array, depth: int, line: int,
		file: Restepped) -> int:
	var now: int = int(file.block[line])
	var to: int = -1
	for part: int in thing:
		for other: Variant in (measured["near"] as Dictionary).get(part, {}):
			if thing.has(int(other)):
				continue
			var held_by: int = _at_depth(measured, int(other), depth, file)
			if held_by < 0 or not file.block.has(held_by) \
					or file.section_of[held_by] != file.section_of[line]:
				continue
			var step: int = int(file.block[held_by])
			if step > now and (to < 0 or step < to):
				to = step
	return to


## The line of [param id]'s placing at [param depth] (0 the model's own),
## as the file has it. Up to dd713c90e the written text's line was taken for
## the file's, and from the second pass on the wrong lines moved.
## Read off the text measured, which [param file] last wrote: the file's line.
static func _at_depth(measured: Dictionary, id: int, depth: int, file: Restepped) -> int:
	var lines: PackedStringArray = str(measured["origin"].get(id, "")).split("/")
	return file.of_written(int(lines[depth])) if depth < lines.size() and not lines[depth].is_empty() \
		else -1


static func _origins(step: Instructions.Step, origin_of: Callable) -> Array:
	var out: Array = []
	for id: int in step.brick_ids:
		out.append(origin_of.call(id))
	for copy: PackedInt64Array in step.copies:
		for id: int in copy:
			out.append(origin_of.call(id))
	out.sort()
	return out


## How many parts the share's own steps test puts in the air and hides.
func _shared_count(text: String) -> Array:
	var tested: Dictionary = (await SharedPages.attach_tested(text, _library, _store))["tested"]
	var tests: Dictionary = tested.get("tests", {})
	if not tests.has("steps"):
		return [-1, -1]
	if bool((tests["steps"] as Dictionary).get("ok", false)):
		return [0, 0]
	var said: Array = Tested.said_all.get("steps", [])
	var air: int = said.filter(func(line: Variant) -> bool: return str(line).ends_with("in the air")).size()
	return [air, said.size() - air]


func _forget(name: String) -> void:
	DirAccess.remove_absolute(ModelStore.saved_path(name))
	var folder: String = ModelVersions.folder(ModelStore._safe_name(name))
	if DirAccess.dir_exists_absolute(folder):
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


# -- the file's lines, moved ----------------------------------------------------------


## A file's lines, each part line in a step of its section (its block: the
## lines between two 0 STEP lines), moved only to a later one of the same
## section. Written: every line but a part's and a STEP line where it was; a
## part moved in at the start of the step it went to, with the COPY line
## that says which copy it places; a STEP line only between two steps that
## have parts; a step after the section's last, before its last lines.
class Restepped extends RefCounted:
	var lines: PackedStringArray
	var section_of: PackedInt32Array = PackedInt32Array()
	var block: Dictionary = {}          ## part line -> its step in its section, now
	var was: Dictionary = {}            ## part line -> the file's
	var blocks: PackedInt32Array = PackedInt32Array()  ## section -> its file's steps
	var names: PackedStringArray = PackedStringArray()
	## Each line of the text last written -> the file's line it is, -1 for a
	## STEP line it made: what a measure of that text reads its lines by.
	var written: PackedInt32Array = PackedInt32Array()

	func _init(text: String) -> void:
		lines = text.split("\n")
		for n: int in lines.size():
			written.append(n)
		var section: int = -1
		var at: int = 0
		for n: int in lines.size():
			var line: String = lines[n].strip_edges()
			if line.begins_with("0 FILE ") or section < 0:
				section += 1
				at = 0
				blocks.append(1)
				names.append(line.substr(7) if line.begins_with("0 FILE ") else "")
			section_of.append(section)
			if line == "0 STEP":
				at += 1
				blocks[section] = at + 1
			elif line.begins_with("1 "):
				block[n] = at
				was[n] = at

	## The file's line that line [param n] of the text last written is.
	func of_written(n: int) -> int:
		return written[n] if n >= 0 and n < written.size() else -1

	func section_name(line: int) -> String:
		return names[section_of[line]]

	func later(line: int, to: int) -> void:
		block[line] = maxi(int(block[line]) + 1, to)
		blocks[section_of[line]] = maxi(blocks[section_of[line]], int(block[line]) + 1)

	func back(line: int) -> void:
		block[line] = was[line]

	## Whether [param line] places a sub-model of the file (a unit).
	func places(line: int) -> bool:
		var name: String = lines[line].strip_edges().get_slice(" ", 14).to_lower()
		for section: String in names:
			if section.to_lower() == name:
				return true
		return false

	func moved() -> Array:
		var out: Array = []
		for line: int in block:
			if int(block[line]) != int(was[line]):
				out.append(line)
		out.sort()
		return out

	## A COPY line saying which copy the reference after it places goes with it.
	func _attached(n: int) -> bool:
		return lines[n].strip_edges().begins_with(COPY_META) and n + 1 < lines.size() \
			and block.has(n + 1)

	func text() -> String:
		var order: Array = []
		var n: int = 0
		while n < lines.size():
			var section: int = section_of[n]
			var end: int = n
			while end < lines.size() and section_of[end] == section:
				end += 1
			order.append_array(_section(n, end))
			n = end
		var out := PackedStringArray()
		written = PackedInt32Array()
		for at: int in order:
			out.append(lines[at] if at >= 0 else "0 STEP")
			written.append(at)
		return "\n".join(out)

	## The file's lines of the section from [param from] to [param to] in the
	## order they are written, -1 for a STEP line made.
	func _section(from: int, to: int) -> Array:
		# Its last lines: those after its last part or STEP line, as they are.
		var tail: int = to
		while tail > from and not lines[tail - 1].strip_edges().begins_with("1 ") \
				and lines[tail - 1].strip_edges() != "0 STEP":
			tail -= 1
		var count: int = blocks[section_of[from]]
		var parts_in: Array = []
		# Each step's lines in an Array: a PackedStringArray read out of an
		# Array is a copy, and what was appended to it went nowhere.
		var kept: Array = []
		for _b: int in count:
			parts_in.append(0)
			kept.append([])
		var moved_in: Array = []
		for _b: int in count:
			moved_in.append([])
		var at: int = 0
		var steps_at: Array = []        # the file's STEP lines, by the step they open
		for n: int in range(from, tail):
			var line: String = lines[n].strip_edges()
			if line == "0 STEP":
				at += 1
				steps_at.append(n)
				continue
			if block.has(n):
				parts_in[int(block[n])] += 1
				if int(block[n]) == at:
					(kept[at] as Array).append(n)
				else:
					if n > from and _attached(n - 1):
						(moved_in[int(block[n])] as Array).append(n - 1)
					(moved_in[int(block[n])] as Array).append(n)
				continue
			if _attached(n) and int(block[n + 1]) != at:
				continue
			(kept[at] as Array).append(n)
		var out: Array = []
		var any_before: bool = false
		for b: int in count:
			var has_parts: bool = int(parts_in[b]) > 0
			if b > 0 and has_parts and any_before:
				out.append(steps_at[b - 1] if b - 1 < steps_at.size() else -1)
			out.append_array(moved_in[b])
			out.append_array(kept[b])
			any_before = any_before or has_parts
		for n: int in range(tail, to):
			out.append(n)
		return out

	## The lines of [param after] that are not [param before]'s in the same
	## section, or the other way, besides STEP lines: "section: line".
	static func other_changes(before: String, after: String) -> Array:
		var a: Dictionary = _counted(before)
		var b: Dictionary = _counted(after)
		var out: Array = []
		for key: String in a:
			if int(b.get(key, 0)) != int(a[key]):
				out.append(key)
		for key: String in b:
			if not a.has(key):
				out.append(key)
		return out

	static func _counted(text: String) -> Dictionary:
		var out: Dictionary = {}
		var section: String = ""
		for line: String in text.split("\n"):
			if line.strip_edges().begins_with("0 FILE "):
				section = line.strip_edges()
			if line.strip_edges() == "0 STEP":
				continue
			var key: String = section + ": " + line
			out[key] = int(out.get(key, 0)) + 1
		return out
