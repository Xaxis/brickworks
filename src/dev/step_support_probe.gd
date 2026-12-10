## Every bundled model's own steps build from the ground up: no step puts a
## part down with nothing under it shown yet (reds9, 2026-12-10). The corner
## shop's step 1 was a 1 x 1 brick 32 LDU over the baseplate, its plate and the
## bricks under it put down in later steps.
##
##   godot --headless --path . --script src/dev/step_support_probe.gd
##   godot --headless --path . --script src/dev/step_support_probe.gd -- --only=corner_shop --tested --how=mend --write=DIR
##
## What holds a part is the planner's own reading (Instructions' Node2.needs:
## what a part is put after, what it rests on, hangs from and is held by) and
## the Tested mark's joints (Tested.holds_into: studs, what is seated, every
## joint, a pane in its frame). A new part stands when it needs nothing the
## model has (a build's first part, held in the hand: a kart's chassis before
## its wheels), is on the finished model's floor, or needs or is joined to a
## part that stands, shown by then. The steps test (Tested.Steps) takes every
## first step's parts as standing wherever they are, and the lowest point built
## so far as the floor, so a first step resting on a plate yet to come passed
## it. A sub-assembly built in the hand (a callout) is judged where it is put
## on, whole; an author's sub-model, as the steps test begins one, stands from
## its first step.
##
## Each of models/*.ldr with steps of its own (0 STEP lines) is read as an
## open reads it (SharedPages.pages_for) and its steps as the app keeps them
## (Instructions.plan, the author's). --tested says the Tested mark's verdict
## too. --write=DIR writes each model that fails re-stepped to DIR (--dir=DIR
## reads models from there instead): --how=mend keeps the author's steps and
## moves each part put down in the air to the first step that shows what holds
## it, as HeldSteps makes a part wait (--how=held then gives them HeldSteps'
## own mend too); --how=planned and --how=alone take the planner's steps, with
## HeldSteps' mend and without. The corner shop is the planner's alone
## (reds9): its author laid the baseplate at step 14, so the author's steps
## mended put 88 parts in step 1, and HeldSteps' mend pulls 252 parts into the
## baseplate's step; alone it builds up from the baseplate eight parts a step,
## and hides 37 parts where the author's steps hid 70. The same lines, byte for
## byte, each part's line in the step that puts it on the model, only the
## 0 STEP lines moved (a file with sub-models, or a line between steps that is
## not a part's, is not written).
extends SceneTree

const MODELS := "res://models/"

var _failures: int = 0
var _passed: int = 0
var _library: PartLibrary
var _store: ModelStore
var _only: String = ""
var _dir: String = MODELS
## How a model that fails is re-stepped for --write: "mend" (the author's
## steps, each part that would be in the air waiting for the first step that
## shows what holds it), "planned" (the planner's steps, HeldSteps mending
## them) or "alone" (the planner's alone).
var _how: String = "mend"
var _write: String = ""
var _tested: bool = false
var _held_mend: bool = false


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.substr(7)
		elif arg.begins_with("--dir="):
			_dir = arg.substr(6).trim_suffix("/") + "/"
		elif arg.begins_with("--how="):
			_how = arg.substr(6)
		elif arg.begins_with("--write="):
			_write = arg.substr(8)
		elif arg == "--tested":
			_tested = true
	_run()


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	_store = ModelStore.new()
	_store.world = world
	_store.library = _library
	_store.builder = builder
	_store.keeps = false
	await process_frame

	var files: Array = Array(DirAccess.get_files_at(_dir)).filter(func(f: String) -> bool:
		return f.ends_with(".ldr") or f.ends_with(".mpd"))
	files.sort()
	var judged: int = 0
	for file: String in files:
		if not _only.is_empty() and file.get_basename() != _only:
			continue
		var text: String = FileAccess.get_file_as_string(_dir + file)
		var model: LdrModel = LdrModel.parse(text, "model")
		if model == null or not model.steps_are_kept():
			continue
		judged += 1
		var began: int = Time.get_ticks_msec()
		var read: Dictionary = await _read(text, model, true)
		if read.is_empty():
			_ok(false, "%s opens with its parts and its steps" % file)
			continue
		var faults: Array = read["faults"]
		print("  %s: %d parts, %d steps (the most parts in one %d), %d ms%s" % [file, int(read["parts"]),
			int(read["steps"]), int(read["most"]), Time.get_ticks_msec() - began,
			"; %d held by nothing read in the finished model either (the whole test's)" % int(read["never"])
				if int(read["never"]) > 0 else ""])
		for fault: String in faults.slice(0, 12):
			print("      " + fault)
		if faults.size() > 12:
			print("      ... and %d more" % (faults.size() - 12))
		_ok(faults.is_empty(), "%s: every step's new parts go onto what is already built or the ground%s"
			% [file, "" if faults.is_empty() else " (%d not)" % faults.size()])
		if _tested:
			var found: Dictionary = (await SharedPages.attach_tested(text, _library, _store))["tested"]
			print("    Tested: %s" % (Tested.words(found) if found.has("tests") else "not tested"))
			var steps_test: Dictionary = (found.get("tests", {}) as Dictionary).get("steps", {})
			print("    its steps test: %s" % str(steps_test.get("why", "")))
		if _write.is_empty() or faults.is_empty():
			continue
		var out: String = ""
		if _how == "mend" or _how == "held":
			out = _restepped(text, {"lines": read["lines"], "order": _mended(read)})
			# Then, for "held", the mend the planner gives its own steps
			# (HeldSteps): what the steps would hide goes in sooner, with what
			# holds it; and what that puts in the air waits again, a few rounds.
			for round: int in (4 if _how == "held" else 0):
				if out.is_empty():
					break
				_held_mend = true
				var held: Dictionary = await _read(out, LdrModel.parse(out, "model"), true)
				_held_mend = false
				var left: Array = held.get("faults", [0])
				print("    round %d, HeldSteps then this check: %s; %d in the air" % [round + 1,
					str(HeldSteps.said), left.size()])
				out = _restepped(out, held) if left.is_empty() else \
					_restepped(out, {"lines": held["lines"], "order": _mended(held)})
				if left.is_empty():
					break
		else:
			if _how == "alone":
				HeldSteps.mends = false
			var planned: Dictionary = await _read(text, model, false)
			HeldSteps.mends = true
			var theirs: Array = planned.get("faults", [])
			print("    the planner's steps (%s): %d steps (the most parts in one %d), %d put down with nothing under them"
				% [_how, int(planned.get("steps", 0)), int(planned.get("most", 0)), theirs.size()])
			if theirs.is_empty():
				out = _restepped(text, planned)
		if out.is_empty():
			print("    not written: a file of sub-models, a line between steps not a part's, or faults left")
			continue
		var path: String = _write.path_join(file)
		var handle := FileAccess.open(path, FileAccess.WRITE)
		handle.store_buffer(out.to_utf8_buffer())
		handle.close()
		print("    written re-stepped (%s): %s" % [_how, path])
		var again: Dictionary = await _read(out, LdrModel.parse(out, "model"), true)
		print("    re-stepped: %d steps (the most parts in one %d), %d put down with nothing under them"
			% [int(again.get("steps", 0)), int(again.get("most", 0)), (again.get("faults", [0]) as Array).size()])
		if _tested:
			var found: Dictionary = (await SharedPages.attach_tested(out, _library, _store))["tested"]
			print("    re-stepped, Tested: %s" % (Tested.words(found) if found.has("tests") else "not tested"))
	_ok(judged > 0 or not _only.is_empty(), "%d bundled models with steps of their own were judged" % judged)
	print("%d ok, %d FAILED" % [_passed, _failures] if _failures else
		"step_support: every bundled model's steps build from the ground up (%d ok)" % _passed)
	quit(1 if _failures else 0)


## The author's steps of [param read] with each thing put down in the air
## moved to the end of the first step that shows what holds it, as HeldSteps
## makes a part wait ("only a part that would be in the air waits, for the
## first step where it is held"); everything else where the author put it.
## A step left with nothing is gone.
static func _mended(read: Dictionary) -> Array:
	var order: Array = read["order"]
	var waits: Dictionary = read["waits"]     ## first id of a thing -> the step it is held at
	var out: Array = []
	for n: int in order.size():
		out.append(PackedInt64Array())
	for n: int in order.size():
		for thing: PackedInt64Array in (read["things"][n] as Array):
			var at: int = int(waits.get(thing[0], n))
			var into: PackedInt64Array = out[at]
			into.append_array(thing)
			out[at] = into
	return out.filter(func(put: PackedInt64Array) -> bool: return not put.is_empty())


## [param text] put down as an open puts it (SharedPages.pages_for), its steps
## the author's ([param authored]) or the planner's, and judged: {"parts",
## "steps", "faults": [words], "order": [[brick ids a step puts on the model],
## ...], "lines": {brick id: file line}}, or {} when it does not open.
func _read(text: String, model: LdrModel, authored: bool) -> Dictionary:
	var world := BrickWorld.new()
	world.library = _library
	world.hold_drawing()
	get_root().add_child(world)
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
	if known.is_empty():
		world.queue_free()
		return {}
	var pairs: Array = []
	for placement: LdrModel.Placement in known:
		pairs.append([placement.part_id, placement.transform])
	var up := Vector3(0.0, ModelStore._lift_from(_store.lowest_of(pairs),
		model.author.strip_edges() != "Brickworks"), 0.0)
	if authored:
		world.unit_steps = model.unit_steps.duplicate()
	var lines: Dictionary = {}
	# A part's own line, in a file of one model: a sub-model's parts are
	# written where it is, not where it is placed.
	var with_lines: bool = not ("\n" + text).contains("\n0 FILE ")
	for placement: LdrModel.Placement in known:
		var at: Transform3D = placement.transform
		at.origin += up
		var id: int = world.add_brick(placement.part_id, placement.color_code, at)
		if id == 0:
			world.queue_free()
			return {}
		var brick: BrickWorld.Brick = world.get_brick(id)
		brick.group = placement.group
		brick.unit = placement.unit
		brick.step = placement.step
		lines[id] = placement.line if with_lines and placement.unit.is_empty() else -1
	var steps: Array[Instructions.Step] = Instructions.plan(world, _library, {}, {},
		authored and AuthorSteps.any(world))
	if _held_mend:
		await HeldSteps.mend_into(steps, world, _library)
	var bricks: Array = []
	var lattice := BrickLattice.new()
	lattice.keeps_columns = false
	for brick: BrickWorld.Brick in world.bricks():
		var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if mesh != null:
			bricks.append(brick)
			lattice.occupy_boxes(brick.id, _store.builder.boxes_for(mesh, brick.transform))
	var holding: Dictionary = {}
	await Tested.holds_into(holding, bricks, lattice, _library)
	# What the planner puts each part after: what it rests on, hangs from and
	# is held by (Instructions.worked_out's first stages).
	var nodes: Array[Instructions.Node2] = Instructions._survey(world, _library, {})
	Instructions._find_supports(nodes, world, _library)
	Instructions._find_joints(nodes, world, _library)
	Instructions._tidy_needs(nodes)
	Instructions._find_hangers(nodes)
	# What each part rests on from below, as the planner reads it: the parts
	# whose studs it sits on (Node2.carries) and, off studs, what its box
	# sits on (Node2.boxed). Not all the planner puts it after: a kart's
	# Technic brick, nothing beneath it, goes in with the plate it is pressed
	# up under (Node2.under), and a builder begins the kart with it in hand.
	var needs: Dictionary = {}
	for node: Instructions.Node2 in nodes:
		needs[node.id] = PackedInt64Array(node.boxed)
	for node: Instructions.Node2 in nodes:
		for other: int in node.carries:
			if needs.has(other):
				var mine: PackedInt64Array = needs[other]
				mine.append(node.id)
				needs[other] = mine
	# A part resting on nothing stands where it is begun only with nothing of
	# the model under it at all: a kart's chassis over the open floor between
	# its wheels, not a window over the course of bricks it ends up on.
	var based: Dictionary = {}
	for node: Instructions.Node2 in nodes:
		if not (needs[node.id] as PackedInt64Array).is_empty():
			continue
		var foot: AABB = node.box.grow(-1.0)
		var over: bool = false
		for other: Instructions.Node2 in nodes:
			if other != node and other.box.end.y <= node.box.position.y + 1.0 \
					and other.box.position.x < foot.end.x and other.box.end.x > foot.position.x \
					and other.box.position.z < foot.end.z and other.box.end.z > foot.position.z:
				over = true
				break
		if not over:
			based[node.id] = true
	needs["based"] = based
	var judged: Dictionary = _judge(steps, holding, needs, world)
	world.queue_free()
	judged["parts"] = bricks.size()
	judged["steps"] = int(Instructions.count(steps)["steps"])
	judged["lines"] = lines
	return judged


## The steps judged on what holds what: each new part on the model stands
## when it rests on nothing the model has (the planner gives it no needs: a
## build's first part, held in the hand, or one on the floor), on the
## finished model's floor, or on or joined to a part that stands, shown by
## then. "Rests on" is the planner's (Node2.needs: what a part is put after,
## what it rests on, hangs from and is held by), "joined" the Tested mark's
## (Tested.holds_into's near: studs, what is seated, every joint).
func _judge(steps: Array[Instructions.Step], holding: Dictionary, needs: Dictionary,
		world: BrickWorld) -> Dictionary:
	var bottom: Dictionary = holding["bottom"]
	var based: Dictionary = needs.get("based", {})
	var floor_cell: int = int(holding["floor"])
	# Both ways: joined either way round, and what a part needs to the part
	# that needs it, so a part stands once one thing it needs stands.
	var near: Dictionary = {}         ## id -> what it may hold up
	var holds: Dictionary = {}        ## id -> what may hold it up
	for id: int in holding["near"]:
		near[id] = (holding["near"][id] as Dictionary).duplicate()
		holds[id] = (holding["near"][id] as Dictionary).duplicate()
	for id: int in holds:
		for other: int in needs.get(id, PackedInt64Array()):
			if near.has(other):
				(near[other] as Dictionary)[id] = true
				(holds[id] as Dictionary)[other] = true
	var shown: Dictionary = {}        ## id -> true, on the model
	var supported: Dictionary = {}    ## id -> true
	var begun: Dictionary = {}        ## an author's sub-model begun -> begun in the hand
	var lowest: Dictionary = {}       ## one begun in the hand -> its lowest cell so far
	var faults: Array = []
	var order: Array = []
	var all_things: Array = []        ## per entry of order, its things
	var aloft: Dictionary = {}        ## a thing's first id -> true, in the air
	var waits: Dictionary = {}        ## a thing's first id -> the entry of order it is held at
	var numbers: Dictionary = {}      ## ...and that step's number
	var most: int = 0
	for step: Instructions.Step in steps:
		if step.in_callout():
			continue
		# What the step puts on the model: each copy of a sub-assembly whole,
		# then each part of its own.
		var things: Array = []
		for copy: PackedInt64Array in step.copies:
			var mine := PackedInt64Array()
			for id: int in copy:
				if near.has(id) and not shown.has(id):
					mine.append(id)
			if not mine.is_empty():
				things.append(mine)
		for id: int in step.brick_ids:
			if near.has(id) and not shown.has(id) and not things.any(
					func(t: PackedInt64Array) -> bool: return t.has(id)):
				things.append(PackedInt64Array([id]))
		var fresh: Dictionary = {}
		var put := PackedInt64Array()
		for thing: PackedInt64Array in things:
			for id: int in thing:
				fresh[id] = true
				put.append(id)
		order.append(put)
		all_things.append(things)
		most = maxi(most, put.size())
		# An author's sub-model whose first parts stand on nothing shown is
		# begun in the hand, as the steps test begins one (Tested.Steps.take):
		# those stand, and its parts after them stand on its own lowest point
		# as built so far, not the model's floor (the castle's back wall, a
		# course of bricks laid side by side before the base it goes on).
		var section: String = step.authored_in if step.authored_step >= 0 else ""
		var first: bool = not section.is_empty() and not begun.has(section)
		if first:
			begun[section] = not fresh.keys().any(func(id: int) -> bool:
				return int(bottom[id]) <= floor_cell + Balance.ON_FLOOR or _held_by(id, holds, supported))
			if begun[section]:
				lowest[section] = fresh.keys().map(func(id: int) -> int: return int(bottom[id])).min()
		var in_hand: bool = bool(begun.get(section, false))
		var floor_here: int = int(lowest[section]) if in_hand else floor_cell
		for id: int in fresh:
			shown[id] = true
			if in_hand:
				lowest[section] = mini(int(lowest[section]), int(bottom[id]))
		for id: int in fresh:
			if first and in_hand or int(bottom[id]) <= floor_here + Balance.ON_FLOOR \
					or _held_by(id, holds, supported):
				supported[id] = true
		# Every part it needs standing by now, or put down in this step with
		# it and standing so: where the planner may put it (a kart's chassis
		# begun in the hand, its pins and its Technic brick needing each other).
		# A part on one in the air is in the air too: the corner shop's column
		# of three 1 x 1 bricks, one a step, stood on nothing until step 24.
		var ready: Dictionary = {}
		for id: int in fresh:
			var rests: PackedInt64Array = needs.get(id, PackedInt64Array())
			if not supported.has(id) and (based.has(id) if rests.is_empty()
					else _needs_met(rests, supported, fresh, near)):
				ready[id] = true
		var dropped: bool = true
		while dropped:
			dropped = false
			for id: int in ready.keys():
				if _needs_aloft(needs.get(id, PackedInt64Array()), supported, fresh, ready):
					ready.erase(id)
					dropped = true
		for id: int in ready:
			supported[id] = true
		_spread(fresh, near, supported)
		for thing: PackedInt64Array in things:
			if thing.size() > 1 and Array(thing).any(func(id: int) -> bool: return supported.has(id)):
				for id: int in thing:
					supported[id] = true
		_spread(fresh, near, supported)
		for thing: PackedInt64Array in things:
			if not supported.has(thing[0]):
				aloft[thing[0]] = true
				var brick: BrickWorld.Brick = world.get_brick(thing[0])
				faults.append([thing[0], "Step %d%s: %s%s is put down with nothing under it shown yet" % [step.number,
					" (%s)" % section if not section.is_empty() else "",
					"a sub-assembly of %d parts with " % thing.size() if thing.size() > 1 else "",
					_named(brick.part_id) if brick != null else str(thing[0])]])
		# What was in the air is held once what holds it comes: the step it
		# waits for.
		_spread(shown, near, supported)
		for held: int in aloft.keys():
			if supported.has(held):
				waits[held] = order.size() - 1
				numbers[held] = "%d%s" % [step.number, " (%s)" % section if not section.is_empty() else ""]
				aloft.erase(held)
	# A part the finished model itself holds by nothing this reads (a 1 x 1
	# resting on a slope's face) is the whole test's to judge, not the steps':
	# no order of steps would hold it.
	var said: Array = []
	for fault: Array in faults:
		if numbers.has(fault[0]):
			said.append(str(fault[1]) + ", held from step %s" % str(numbers[fault[0]]))
	return {"faults": said, "order": order, "things": all_things, "waits": waits, "most": most,
		"never": faults.size() - said.size()}


## Every part of [param wanted] the model has stands, or comes in this step.
static func _needs_met(wanted: PackedInt64Array, supported: Dictionary, fresh: Dictionary,
		near: Dictionary) -> bool:
	for other: int in wanted:
		if near.has(other) and not supported.has(other) and not fresh.has(other):
			return false
	return true


## A part of [param wanted] comes in this step and will not stand.
static func _needs_aloft(wanted: PackedInt64Array, supported: Dictionary, fresh: Dictionary,
		ready: Dictionary) -> bool:
	for other: int in wanted:
		if fresh.has(other) and not ready.has(other) and not supported.has(other):
			return true
	return false


static func _held_by(id: int, near: Dictionary, supported: Dictionary) -> bool:
	for other: int in (near[id] as Dictionary):
		if supported.has(other):
			return true
	return false


## Support carried through [param among] by what joins them.
static func _spread(among: Dictionary, near: Dictionary, supported: Dictionary) -> void:
	var queue: Array[int] = []
	for id: int in among:
		if supported.has(id):
			queue.append(id)
	while not queue.is_empty():
		var here: int = queue.pop_back()
		for next: int in (near[here] as Dictionary):
			if among.has(next) and not supported.has(next):
				supported[next] = true
				queue.append(next)


func _named(part: String) -> String:
	var info: PartLibrary.PartInfo = _library.parts.get(part)
	return "%s (%s)" % [info.name if info != null else part, part]


## [param text]'s lines with each part's line in the step [param planned]
## puts it on the model in, and a 0 STEP after each step: "" when a part has
## no line of its own (a sub-model's) or a line between the first part and
## the last is neither a part's nor a 0 STEP.
static func _restepped(text: String, planned: Dictionary) -> String:
	var rows: PackedStringArray = text.split("\n")
	var lines: Dictionary = planned["lines"]
	var first: int = -1
	var last: int = -1
	var parts: Dictionary = {}
	for n: int in rows.size():
		var row: String = rows[n].strip_edges()
		if row.begins_with("1 "):
			parts[n] = true
			first = n if first < 0 else first
			last = n
	if first < 0:
		return ""
	var step_row: String = ""
	for n: int in range(first, last + 1):
		var row: String = rows[n].strip_edges()
		if parts.has(n):
			continue
		if row == "0 STEP":
			step_row = rows[n]
			continue
		if not row.is_empty():
			return ""
	if step_row.is_empty():
		step_row = "0 STEP\r" if rows[first].ends_with("\r") else "0 STEP"
	var placed: Dictionary = {}
	var out := PackedStringArray()
	for n: int in first:
		out.append(rows[n])
	for put: PackedInt64Array in planned["order"]:
		var any: bool = false
		for id: int in put:
			var line: int = int(lines.get(id, -1))
			if line < 0 or not parts.has(line) or placed.has(line):
				return ""
			placed[line] = true
			out.append(rows[line])
			any = true
		if any:
			out.append(step_row)
	if placed.size() != parts.size():
		return ""
	# What followed the last part's step, as it was.
	var tail: int = last + 1
	if tail < rows.size() and rows[tail].strip_edges() == "0 STEP":
		tail += 1
	for n: int in range(tail, rows.size()):
		out.append(rows[n])
	return "\n".join(out)


func _ok(passed: bool, what: String) -> void:
	if passed:
		_passed += 1
		print("  ok    %s" % what)
	else:
		_failures += 1
		print("  FAIL  %s" % what)
