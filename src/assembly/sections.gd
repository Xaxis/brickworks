## Sections: a model split the way a builder builds it, a section pulled out
## of the model to work on and put back, and a section weighed on its own.
##
## A set is not built as one heap. Its parts come in numbered bags, and a
## bag builds a section: the base, a wall, the roof, a wing built in the
## hand and put on. Each is one piece when it is done, joined to what came
## before by a few joints, and of a size a person finishes in a sitting.
## The owner (2026-10-16): builders build "one section at a time", and the
## CAD "should be able to intelligently break out sections that users define
## into groups" that "can be separated out and evaluated individually".
##
## Suggesting
## ----------
## [method suggest] reads the model the way two things here already do and
## adds no third reading of its own:
##   the booklet's planner (Instructions): what rests on what, which
##     sub-builds are built on the side (a sub-model that holds together, a
##     minifigure, a hose), and so the order the sections come in;
##   the build check's joint graph, as Balance builds it: the stud joints
##     the lattice holds (Stability.contacts) and the pins, axles, clips,
##     hinges and glue (Joints), each with how much holds it.
## The parts are gathered into units that never part: a sub-assembly the
## model already has that fits in a section and is one piece, and the
## planner's sub-builds. Then the booklet's own order is cut, not the model
## in space: a bag is a run of the build, so what a section needs is in it
## or an earlier one and the sections are built one after another. Cutting
## the model where it is held least, in space, gave Sungnyemun's two halves
## side by side, each built onto the other (2026-10-16). The cuts fall near
## every bag's worth (about one for every 90 parts, at least two, at most
## 40) where least holds the units before to the units after; each run is
## then its pieces by the joint graph, so each section is one piece, and a
## piece under 0.3 of a bag goes in with the one it is held to most.
## Minifigures are a section of their own, as a set bags them.
##
## Breaking out
## ------------
## [method break_out] moves a section's parts away from the model the way
## it comes off — up off the studs it stands on, or out to the side it is
## pinned to — clear of the rest by two studs, by whole studs and whole
## bricks so it stays on the lattice, as one undo step. Where each part
## stood is kept with the model (BrickWorld.broken_out), so [method put_back]
## puts each exactly there, to the bit, as one more; a part put in while it
## was out goes back by the same offset. A file is written with every
## section put back (BrickWorld.home_of).
class_name Sections
extends RefCounted

## Fewer parts than this is built in one go: nothing to suggest.
const SMALLEST := 24
## Parts to a section, about: a bag's worth. A 300-part set comes in three
## or four bags and a 1,000-part one in ten or so.
const PER_SECTION := 90.0
const MOST := 40
## A section is let grow to this times the average before it stops taking
## parts, and one smaller than SMALL_SHARE of it is folded into the one it
## is held to most.
const GROW := 1.7
const SMALL_SHARE := 0.3
## How much a pin, an axle, a clip or a hinge holds against a stud.
const LINK := 2.0
## How much a part seated in another holds, by no stud and no joint the
## connectors name: a cone threaded on an antenna, a stick in its socket, a
## plate in a slope's hollow. As one stud: it holds by its fit, less than a
## pin and its collar.
const SEATED := 1.0
## How far clear of the rest a section broken out stands, in LDU: two studs
## to the side, two bricks above.
const CLEAR_SIDE := 40.0
const CLEAR_UP := 48.0

var world: BrickWorld
var library: PartLibrary
var builder: Builder
var assemblies: Assemblies
## The baseplate: never in a section.
var scenery: Dictionary = {}


## One section suggested.
class Suggestion extends RefCounted:
	## Its place in the build, from 1: bag 1 is built first.
	var number: int = 0
	var name: String = ""
	var ids: PackedInt64Array = PackedInt64Array()
	## What joins it to the rest: stud joints, as studs, and pins, axles,
	## clips and hinges.
	var studs: int = 0
	var links: int = 0
	## The sections it is built onto, by number.
	var onto: PackedInt32Array = PackedInt32Array()
	## Minifigures, or parts touching nothing: a section by what they are,
	## not one piece.
	var apart: bool = false
	## The way it comes off the model.
	var way: Vector3 = Vector3.UP
	## The sub-assembly it would be made in ("" the model).
	var level: String = ""

	func joints() -> int:
		return studs + links

	func said() -> String:
		var line: String = "%d. %s: %d part%s" % [number, name, ids.size(),
			"" if ids.size() == 1 else "s"]
		if apart:
			return line + ", built apart"
		line += ", joined by %s" % Sections.joins_words(studs, links)
		if not onto.is_empty():
			var numbers := PackedStringArray()
			for n: int in onto:
				numbers.append(str(n))
			line += ", built onto %s" % ", ".join(numbers)
		return line + ", comes off %s" % Sections.way_words(way)

	func to_dict() -> Dictionary:
		var onto_list: Array = []
		for n: int in onto:
			onto_list.append(n)
		return {"number": number, "name": name, "parts": ids.size(), "studs": studs,
			"links": links, "onto": onto_list, "apart": apart,
			"comes_off": Sections.way_words(way)}


## The last suggestion, and the level it was made at.
var suggested: Array[Suggestion] = []
var level: String = ""
## Why nothing was suggested, or "".
var why_none: String = ""
signal suggested_changed()
## Each ask for a suggestion, and each dismissal, numbered. A suggestion is
## worked out over frames, and meanwhile the person (or a session) may ask
## again, dismiss it or open another model: [member suggested] is then
## another's. One still being worked out for an older ask is let go when it
## next resumes, and never shown. Built into [member suggested] as it went,
## 10179-1's was read by index while a second ask had emptied it: out of
## bounds in every frame, the first ask never ended, and its job held the
## app busy (sectmove3).
var _asked: int = 0
## What a suggestion let go says ([member _asked]).
const LET_GO := "stopped before it was done: asked again, put away, or another model opened"


static func joins_words(studs: int, links: int) -> String:
	var bits := PackedStringArray()
	if studs > 0:
		bits.append("%d stud%s" % [studs, "" if studs == 1 else "s"])
	if links > 0:
		bits.append("%d pin, axle or clip joint%s" % [links, "" if links == 1 else "s"])
	return "nothing" if bits.is_empty() else " and ".join(bits)


static func way_words(way: Vector3) -> String:
	if way.y > 0.5:
		return "upward"
	if way.y < -0.5:
		return "downward"
	if absf(way.x) > absf(way.z):
		return "to the right" if way.x > 0.0 else "to the left"
	return "to the front" if way.z > 0.0 else "to the back"


static func _pair(a: int, b: int) -> int:
	return Stability.pair_of(a, b)


## How much a pair of [param graph]'s "links" holds ([method graph_of]): a
## pin, an axle, a clip, a hinge or glue [constant LINK], a part seated in
## another and nothing else [constant SEATED].
static func link_holds(graph: Dictionary, key: int) -> float:
	if (graph["seated"] as Dictionary).has(key) and not (graph["turns"] as Dictionary).has(key) \
			and not (graph["pins"] as Dictionary).has(key) and not (graph["fixed"] as Dictionary).has(key):
		return SEATED
	return LINK


# -- reading the model ----------------------------------------------------------


## The level a suggestion is made at: the assembly being edited, or the
## model; and inside the one sub-assembly that holds all of it, when one
## does (a file whose main model is a sub-model of its own).
func _level() -> String:
	var at: String = assemblies.entered if assemblies != null else ""
	for _depth: int in 8:
		var bricks: Array = _bricks_in(at)
		if bricks.is_empty():
			return at
		var first: String = ""
		var one: bool = true
		for brick: BrickWorld.Brick in bricks:
			var below: String = Assemblies.child_of(at, Assemblies.path_of(brick))
			if below.is_empty() or (not first.is_empty() and below != first):
				one = false
				break
			first = below
		if not one or first.is_empty():
			return at
		at = first
	return at


## The model's parts at [param at], the baseplate left out.
func _bricks_in(at: String) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		if Assemblies.within(Assemblies.path_of(brick), at):
			out.append(brick)
	return out


## The build check's joint graph over [param bricks], as Balance builds it
## ([method graph_of] with this model's library and lattice).
func joint_graph(bricks: Array) -> Dictionary:
	return graph_of(bricks, library, builder.lattice)


## The joint graph over [param bricks] (BrickWorld.Brick, all standing in
## [param lattice]), with nothing of the window: what holds each pair of
## them, as Balance builds its graph. A pair is [method _pair] of two brick
## ids, the lower first. Returns:
##   "studs": pair -> how many studs join them (Stability.stud_joints: by
##     their tips, whichever way they point, or by what rests on what);
##     rigid, but for a single round stud, which turns: the caller asks for
##     studs == 1 and the parts' shapes.
##   "under": pair -> the id of the one under, for a stud pair: the one with
##     the studs.
##   "overlapped": pair -> true for a stud pair the lift read only across
##     covers that overlap, no stud's tip in either: a pin in a beam, a
##     turntable's halves. It holds them as one, but by its pin, axle, hinge
##     or turntable, or seated, not by studs: what joins a section says and
##     weighs it so ([method joins]). And a pair one stud joins into a part
##     turned to it off the square (Stability.stud_joints' "pivots"): it
##     turns on that stud, one joint, weighed as its one stud.
##   "seated": pair -> 1 for a part seated in another, by no stud and no
##     joint the connectors name (stud_joints' "seated" but "beside"): a
##     stick in its socket, a plate in a slope's hollow. In "links" too,
##     weighed as [constant SEATED].
##   "turns": pair -> 1 for a shaft turning in a bore (a hinge's pin in its
##     eye, a turntable, a clip on a bar, a bar in a hollow stud: Joints.rounds)
##     and a ball in a socket (Joints.balls): joints that move.
##   "pins": pair -> 1 for a plug in its socket (Joints.both_ways: a pin in a
##     pin hole, an axle in an axle hole, a ball, a bar in a clip). A pin
##     turns; an axle in a cross hole does not, and this does not tell them
##     apart.
##   "fixed": pair -> 1 for what is held otherwise and never moves (glue, a
##     hose's pieces, magnets: Joints.held_otherwise).
##   "links": pair -> 1 for any of turns, pins, fixed and seated.
static func graph_of(bricks: Array, library: PartLibrary, lattice: BrickLattice) -> Dictionary:
	var own: Dictionary = {}
	for brick: BrickWorld.Brick in bricks:
		own[brick.id] = true
	var judge := Stability.new()
	judge.library = library
	judge.lattice = lattice
	var contacts: Dictionary = judge.contacts(bricks)
	var joints: Dictionary = Stability.stud_joints(contacts, library, lattice)
	var beside: Dictionary = Stability.beside(contacts, library, lattice)
	var studs: Dictionary = joints["studs"]
	var under: Dictionary = joints["under"]
	var entries: Array = []
	for brick: BrickWorld.Brick in bricks:
		var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id)
		if mesh != null:
			entries.append([brick.id, brick.transform, mesh, brick.part_id,
				Assemblies.path_of(brick)])
	var kinds: Dictionary = {"turns": [Joints.rounds(entries), Joints.balls(entries)],
		"pins": [Joints.both_ways(entries)], "fixed": [Joints.held_otherwise(entries, library)]}
	var overlapped: Dictionary = joints["overlapped"]
	if not (joints["pivots"] as Dictionary).is_empty():
		overlapped = overlapped.duplicate()
		overlapped.merge(joints["pivots"])
	var seated: Dictionary = {}
	for key: int in joints["seated"]:
		if not beside.has(key) and own.has(key >> 32) and own.has(key & 0xFFFFFFFF):
			seated[key] = 1
	var out: Dictionary = {"studs": studs, "under": under, "overlapped": overlapped,
		"seated": seated, "links": seated.duplicate()}
	for kind: String in kinds:
		var found: Dictionary = {}
		for held: Dictionary in kinds[kind]:
			for one: Variant in held:
				for other: Variant in held[one]:
					if int(one) != int(other) and own.has(int(one)) and own.has(int(other)):
						found[_pair(int(one), int(other))] = 1
		out[kind] = found
		(out["links"] as Dictionary).merge(found)
	return out


## Pins, axles, balls, clips, hinges, glue and one thing in pieces, as
## Balance._links finds them (Joints).
func _held_otherwise(bricks: Array) -> Array:
	var entries: Array = []
	for brick: BrickWorld.Brick in bricks:
		var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id)
		if mesh != null:
			entries.append([brick.id, brick.transform, mesh, brick.part_id,
				Assemblies.path_of(brick)])
	return [Joints.both_ways(entries), Joints.rounds(entries), Joints.balls(entries),
		Joints.held_otherwise(entries, library)]


# -- suggesting -----------------------------------------------------------------


## From this many parts a suggestion is worked out on a worker, the window
## drawing and answering meanwhile: 10179-1's 5,266 parts held the window
## 9 to 15 s in one frame (2026-10-17).
const ON_A_WORKER_FROM := 600
## The steps [method _cut] says it is at, for the Working bar's count.
const PHASES := 8


## How a builder would split the model, or the sub-assembly being edited,
## into sections. Kept in [member suggested]; [member why_none] says why
## there are none. A coroutine: a big model is read on a worker, said on
## [param job] ("Suggesting sections… 3 of 8") and stopped by its Cancel.
##
## Asked again, dismissed or another model opened before it is done, it is
## let go and gives none ([member _asked]); what it was asked for is then
## the newer one's.
func suggest(job: Working.Job = null) -> Array[Suggestion]:
	_asked += 1
	var ask: int = _asked
	var none: Array[Suggestion] = []
	suggested = []
	why_none = ""
	laps.clear()
	var began: int = Time.get_ticks_usec()
	var made_in: int = world.generation()
	_made_in = made_in
	level = _level()
	var at_level: String = level
	var bricks: Array = _bricks_in(at_level)
	_lap("its parts found", began)
	if bricks.size() < SMALLEST:
		why_none = ("%d parts is built in one go: nothing to split" % bricks.size()
			if not bricks.is_empty() else "nothing built yet")
		suggested_changed.emit()
		return suggested
	var count: int = bricks.size()
	var wanted: int = clampi(roundi(count / PER_SECTION), 2, MOST)
	var cut: Dictionary
	if count < ON_A_WORKER_FROM or OS.has_feature("nothreads"):
		cut = _cut(bricks, wanted)
	else:
		cut = await _cut_on_a_worker(bricks, wanted, job, ask)
		if _let_go(ask, made_in):
			return none
	if cut.is_empty():
		why_none = "stopped before it was done"
		suggested_changed.emit()
		return suggested
	var made: Array[Suggestion] = await _suggest_from(bricks, cut, at_level, ask, made_in)
	if _let_go(ask, made_in):
		return none
	var told: int = Time.get_ticks_usec()
	suggested = made
	suggested_changed.emit()
	_lap("the tree told", told)
	return suggested


## Whether the suggestion asked as [param ask] of the model of generation
## [param made_in] is no longer wanted: asked again or dismissed since, or
## that model gone.
func _let_go(ask: int, made_in: int) -> bool:
	return ask != _asked or world.generation() != made_in


## [method _cut] on a worker, as the build check runs on one
## (Assistant._checked): what it reads made still first, a copy of the
## model and of the lattice, every part's geometry loaded and the tables
## filled on first use filled here; the library holding new arrivals aside
## meanwhile. {} when the job was cancelled.
## How long each piece of the last suggestion took on the window's own
## thread, [what, ms]: what a probe reads to find a slow frame.
var laps: Array = []


func _lap(what: String, since: int) -> int:
	var now: int = Time.get_ticks_usec()
	laps.append([what, snappedf((now - since) / 1000.0, 0.1), Time.get_ticks_msec()])
	return now


func _cut_on_a_worker(bricks: Array, wanted: int, job: Working.Job, ask: int) -> Dictionary:
	await Minifig.index_paced(library)
	var at: int = Time.get_ticks_usec()
	var named: Dictionary = {}
	for brick: BrickWorld.Brick in bricks:
		named[brick.part_id] = true
	for part_id: String in named:
		library.mesh_for(part_id)
		Minifig.slot_for(library.parts.get(part_id))
	at = _lap("parts and tables", at)
	# The copies in a frame of their own, together, so they agree.
	await Engine.get_main_loop().process_frame
	at = Time.get_ticks_usec()
	var still: BrickWorld = world.copy_at_home(false)
	at = _lap("the model copied", at)
	var lattice: BrickLattice = builder.lattice.copy_for_reading()
	at = _lap("the lattice copied", at)
	var ids := PackedInt64Array()
	for brick: BrickWorld.Brick in bricks:
		ids.append(brick.id)
	# The phase the worker is at and whether to stop, each written on one
	# thread and read on the other, under a lock: an Array's element read
	# while the other thread writes it can come back null, and int(null) is
	# a script error (race244).
	var sharing := Mutex.new()
	var shared: Array = [0, false]
	var at_phase := func(k: int) -> bool:
		sharing.lock()
		shared[0] = k
		var stop: bool = shared[1]
		sharing.unlock()
		return stop
	var out: Array = [{}]
	# The joint graph on a worker of its own, beside the order: it needs
	# nothing of it, and one after the other it was two of Orthanc's six
	# seconds (bigmodels2). Handed over under a lock, as the phase is.
	var graphed: Array = [null]
	# Each worker reads a version of the library of its own (begin_reading),
	# never the library: a part made meanwhile waits for none of them.
	var joins: PartLibrary = library.begin_reading()
	var cutting: PartLibrary = library.begin_reading()
	still.library = cutting
	var joining: int = WorkerTasks.add(func() -> void:
		var mine: Array = []
		for brick_id: int in ids:
			mine.append(still.get_brick(brick_id))
		var made: Dictionary = graph_of(mine, joins, lattice)
		sharing.lock()
		graphed[0] = made
		sharing.unlock(), false, "join the sections' parts")
	library.reading_in(joining)
	var graph_of_mine := func(mine: Array) -> Dictionary:
		var made: Variant = null
		while made == null:
			var ended: bool = WorkerThreadPool.is_task_completed(joining)
			sharing.lock()
			made = graphed[0]
			sharing.unlock()
			if made == null and ended:
				# Ended with no graph (a script error on it): read here instead.
				made = graph_of(mine, cutting, lattice)
			elif made == null:
				OS.delay_msec(2)
		return made
	# And what the order's step pictures read of each part from where it
	# is alone, on a third worker beside the planner's reading of the model,
	# which it needs nothing of: read as the order asked, it was a third of
	# Orthanc's order (sectionsfast). Handed over as the graph is.
	var pictured: Array = [null]
	var pictures: PartLibrary = library.begin_reading()
	var picturing: int = WorkerTasks.add(func() -> void:
		var mine: Array = []
		for brick_id: int in ids:
			mine.append(still.get_brick(brick_id))
		var made: Dictionary = Instructions.Pictures.read(mine, pictures)
		sharing.lock()
		pictured[0] = made
		sharing.unlock(), false, "picture the sections' parts")
	library.reading_in(picturing)
	var pictured_mine := func() -> Dictionary:
		var made: Variant = null
		while made == null:
			var ended: bool = WorkerThreadPool.is_task_completed(picturing)
			sharing.lock()
			made = pictured[0]
			sharing.unlock()
			if made == null and ended:
				# Ended with none (a script error on it): asked as it goes.
				return {}
			if made == null:
				OS.delay_msec(2)
		return made
	var task: int = WorkerTasks.add(func() -> void:
		var mine: Array = []
		for brick_id: int in ids:
			mine.append(still.get_brick(brick_id))
		out[0] = _cut(mine, wanted, still, lattice, at_phase, graph_of_mine, pictured_mine,
			cutting), false, "suggest sections")
	library.reading_in(task)
	while not WorkerThreadPool.is_task_completed(task) \
			or not WorkerThreadPool.is_task_completed(joining) \
			or not WorkerThreadPool.is_task_completed(picturing):
		await Engine.get_main_loop().process_frame
		# Cancelled, or asked again or dismissed meanwhile: the worker stops at
		# its next phase.
		sharing.lock()
		var phase: int = shared[0]
		shared[1] = (job != null and job.cancelled) or ask != _asked
		sharing.unlock()
		if job != null:
			job.count(phase, PHASES)
	var gone: bool = ask != _asked
	at = Time.get_ticks_usec()
	WorkerTasks.collect(task)
	library.end_reading(task)
	WorkerTasks.collect(joining)
	library.end_reading(joining)
	WorkerTasks.collect(picturing)
	library.end_reading(picturing)
	# A newer ask's laps are its own.
	if not gone:
		at = _lap("collected", at)
	still.free()
	if not gone:
		at = _lap("the copy freed", at)
	if gone or job != null and job.cancelled:
		return {}
	return out[0]


## The suggestion made of what [method _cut] found: numbered, named, what
## joins each and which way it comes off. Paced: on a big model it is a
## fifth of a second of the window's. Made in a list of its own, handed back
## whole: [member suggested] is another ask's, or none, while this one waits
## for a frame. None where it is let go ([method _let_go]): [param ask] of
## generation [param made_in], at [param at_level].
func _suggest_from(bricks: Array, cut: Dictionary, at_level: String, ask: int,
		made_in: int) -> Array[Suggestion]:
	var list: Array[Suggestion] = []
	var none: Array[Suggestion] = []
	var pace := FramePace.new()
	var began: int = Time.get_ticks_usec()
	var count: int = bricks.size()
	var index_of: Dictionary = cut["index_of"]
	var graph: Dictionary = cut["graph"]
	var groups: Array = cut["sections"]
	var figures: Array = cut["figures"]
	var loose: Array = cut["loose"]
	var cluster_of := PackedInt32Array()
	cluster_of.resize(count)
	cluster_of.fill(-1)
	for c: int in groups.size():
		for n: int in groups[c]:
			cluster_of[n] = c

	var model_box: AABB = _bounds_of_indices(bricks, range(count))
	var studs: Dictionary = graph["studs"]
	var under: Dictionary = graph["under"]
	var links: Dictionary = graph["links"]
	var names_taken: Dictionary = {}
	for path: String in assemblies.paths():
		names_taken[Assemblies.definition(Assemblies.leaf(path))] = true
	for c: int in groups.size():
		var made := Suggestion.new()
		made.level = at_level
		made.number = c + 1
		for n: int in groups[c]:
			made.ids.append((bricks[n] as BrickWorld.Brick).id)
		list.append(made)
	var at: int = _lap("suggestions set up", began)
	# What joins each to the rest, and which way it comes off.
	var sits: Dictionary = {}      ## section -> it stands on another's studs
	var carries: Dictionary = {}   ## section -> another stands on its studs
	var onto: Dictionary = {}
	var tally := func(key: int, is_stud: bool) -> void:
		var a: int = index_of[key >> 32]
		var b: int = index_of[key & 0xFFFFFFFF]
		var ca: int = cluster_of[a]
		var cb: int = cluster_of[b]
		if ca == cb:
			return
		for side: Array in [[ca, a], [cb, b]]:
			var c: int = side[0]
			if c < 0:
				continue
			var made: Suggestion = list[c]
			if is_stud:
				made.studs += int(studs[key])
				var low: int = index_of[int(under[key])]
				if low == int(side[1]):
					carries[c] = true
				else:
					sits[c] = true
			else:
				made.links += 1
	# A pair read only across covers that overlap is held by its pin, axle,
	# hinge or turntable, or seated: one joint, not studs to stand on.
	var overlapped: Dictionary = graph["overlapped"]
	for key: int in studs:
		if pace.due():
			await pace.next()
			if _let_go(ask, made_in):
				return none
		if not overlapped.has(key):
			tally.call(key, true)
		elif not links.has(key):
			tally.call(key, false)
	for key: int in links:
		if pace.due():
			await pace.next()
			if _let_go(ask, made_in):
				return none
		tally.call(key, false)
	at = _lap("joins tallied, over frames", at)
	# What each is built onto: what its parts need first, as the planner has it.
	var needs: Dictionary = cut["needs"]
	for brick_id: int in needs:
		if not index_of.has(brick_id):
			continue
		var c: int = cluster_of[index_of[brick_id]]
		if c < 0:
			continue
		for need: int in needs[brick_id]:
			if index_of.has(need):
				var d: int = cluster_of[index_of[need]]
				if d >= 0 and d != c:
					if not onto.has(c):
						onto[c] = {}
					onto[c][d] = true
	at = _lap("what each is built onto", at)
	# Built in turn: each after every one it needs, the earliest begun first
	# among those ready; a loop of needs is taken where it begins.
	var order: Array = []
	var done: Dictionary = {}
	while order.size() < groups.size():
		var next: int = -1
		for c: int in groups.size():
			if done.has(c):
				continue
			var ready: bool = true
			for d: int in onto.get(c, {}):
				if not done.has(d):
					ready = false
					break
			if ready:
				next = c
				break
		if next < 0:
			for c: int in groups.size():
				if not done.has(c):
					next = c
					break
		done[next] = true
		order.append(next)
	var renumbered: Array[Suggestion] = []
	var new_groups: Array = []
	var new_onto: Dictionary = {}
	var place: Dictionary = {}
	for k: int in order.size():
		place[order[k]] = k
	for k: int in order.size():
		var made: Suggestion = list[order[k]]
		made.number = k + 1
		renumbered.append(made)
		new_groups.append(groups[order[k]])
		var mine: Dictionary = {}
		for d: int in onto.get(order[k], {}):
			mine[place[d]] = true
		new_onto[k] = mine
		if sits.has(order[k]):
			sits[-1 - k] = true
		if carries.has(order[k]):
			carries[-1 - k] = true
	list = renumbered
	groups = new_groups
	onto = new_onto
	at = _lap("put in turn", at)
	for c: int in groups.size():
		if pace.due():
			await pace.next()
			if _let_go(ask, made_in):
				return none
		var made: Suggestion = list[c]
		var box: AABB = _bounds_of_indices(bricks, groups[c])
		made.way = _way(box.get_center() - model_box.get_center(), sits.has(-1 - c),
			carries.has(-1 - c))
		for other: int in onto.get(c, {}):
			made.onto.append(other + 1)
		made.onto.sort()
		made.name = _name(made, box, model_box, bricks, groups[c], names_taken)
	at = _lap("named, over frames", at)
	for apart: Array in [[figures, "Minifigures" if figures.size() > 8 else "Minifigure"],
			[loose, "Loose parts"]]:
		var members: Array = apart[0]
		if members.is_empty():
			continue
		var made := Suggestion.new()
		made.level = at_level
		made.apart = true
		for n: int in members:
			made.ids.append((bricks[n] as BrickWorld.Brick).id)
		made.name = _unused(str(apart[1]), names_taken)
		made.number = list.size() + 1
		list.append(made)
	return list


## [param bricks] cut into about [param wanted] sections the way a set's bags
## cut a build. {"sections": Array of Arrays of indices into bricks, in the
## order they are built; "figures" and "loose": indices; "graph" (the joint
## graph); "index_of": brick id -> index}.
##
## The booklet's own order is cut, not the model in space: a bag is a run
## of the build, so what a section needs is in it or an earlier one, and the
## sections can be built one after another. Cut where least holds the
## parts before to the parts after, near every bag's worth; each run is
## then its pieces, by the joint graph, so each section is one piece.
func _cut(bricks: Array, wanted: int, model: BrickWorld = null, lattice: BrickLattice = null,
		stop_at: Callable = Callable(), graph_given: Callable = Callable(),
		pictured: Callable = Callable(), reading: PartLibrary = null) -> Dictionary:
	if model == null:
		model = world
	if lattice == null:
		lattice = builder.lattice
	# On a worker, the version of the library it reads (_cut_on_a_worker).
	var lib: PartLibrary = reading if reading != null else library
	# Told each phase it reaches, and stopped there when that says so.
	var at_phase := func(k: int) -> bool:
		return stop_at.is_valid() and bool(stop_at.call(k))
	var count: int = bricks.size()
	var index_of: Dictionary = {}
	for n: int in count:
		index_of[(bricks[n] as BrickWorld.Brick).id] = n
	var most: int = ceili(count * GROW / wanted)
	var smallest: int = maxi(3, floori(count * SMALL_SHARE / wanted))

	# The planner's reading of these parts alone, as Instructions.plan reads
	# a model: what rests on what, what it builds on the side, and the order.
	var skip: Dictionary = scenery.duplicate()
	for brick: BrickWorld.Brick in model.bricks():
		if not index_of.has(brick.id):
			skip[brick.id] = true
	if at_phase.call(1):
		return {}
	# What each part rests on, is joined to and hangs from, as the booklet
	# and the timeline read it and keep it (Instructions.read_shape): read
	# once for both, and copies changed here.
	var nodes: Array[Instructions.Node2] = Instructions.read_shape(model, lib, skip, true)
	if at_phase.call(4):
		return {}
	var subs: Array[Instructions.Assembly] = Instructions._find_assemblies(nodes, model, lib)
	Instructions._find_bundles(nodes, model, lib, subs)
	Instructions._frame_turned(subs, model, lib, null)
	if at_phase.call(5):
		for made: Instructions.Assembly in subs:
			made.node = null
		return {}
	var built: Array[Instructions.Node2] = Instructions._contract(nodes, subs)
	var named: bool = Instructions._assign_regions(built, {}, nodes.size())
	# With what the step pictures read beside it (_cut_on_a_worker), if they were.
	var raw: Array = Instructions._sequence(built, named, Instructions._per_step(nodes.size()),
		false, {}, pictured.call() if pictured.is_valid() else {})
	var steps: Array[Instructions.Step] = Instructions._expand(raw, model)
	if at_phase.call(6):
		for made: Instructions.Assembly in subs:
			made.node = null
		return {}
	var position := PackedInt64Array()
	position.resize(count)
	position.fill(0x7FFFFFFF)
	var at: int = 0
	for step: Instructions.Step in steps:
		for brick_id: int in step.brick_ids:
			if index_of.has(brick_id) and position[index_of[brick_id]] == 0x7FFFFFFF:
				position[index_of[brick_id]] = at
			at += 1
		for copy: PackedInt64Array in step.copies:
			for brick_id: int in copy:
				if index_of.has(brick_id) and position[index_of[brick_id]] == 0x7FFFFFFF:
					position[index_of[brick_id]] = at
				at += 1

	# The joint graph, part to part: [param graph_given] has it of these
	# parts when it was read beside the order (_cut_on_a_worker).
	var graph: Dictionary = graph_given.call(bricks) if graph_given.is_valid() \
		else graph_of(bricks, lib, lattice)
	if at_phase.call(7):
		for made: Instructions.Assembly in subs:
			made.node = null
		return {}
	var held: Array = []               ## index -> {index: how much holds them}
	held.resize(count)
	for n: int in count:
		held[n] = {}
	for kind: String in ["studs", "links"]:
		for key: int in graph[kind]:
			var a: int = index_of[key >> 32]
			var b: int = index_of[key & 0xFFFFFFFF]
			var much: float = float(graph["studs"][key]) if kind == "studs" \
				else Sections.link_holds(graph, key)
			held[a][b] = float(held[a].get(b, 0.0)) + much
			held[b][a] = float(held[b].get(a, 0.0)) + much

	# What the planner says each part rests on for certain: what a part or
	# two the joint graph holds to nothing is put with (a tile in clips, a
	# part whose joint the graph does not read).
	var leans: Array = []
	leans.resize(count)
	for n: int in count:
		leans[n] = []
	for node: Instructions.Node2 in nodes:
		if not index_of.has(node.id):
			continue
		var n: int = index_of[node.id]
		# What it rests on for certain: not a guess from a box touching.
		for need: int in node.needs:
			if index_of.has(need) and int(index_of[need]) != n and not need in node.weak:
				(leans[n] as Array).append(int(index_of[need]))

	# Units: what never parts. A sub-assembly the model has, when it fits in
	# a section and is one piece; the planner's sub-builds, figures and hoses.
	var unit := _Sets.new(count)
	var size_of: Dictionary = {}
	for brick: BrickWorld.Brick in bricks:
		var path: String = Assemblies.path_of(brick)
		while not path.is_empty() and path != level:
			size_of[path] = int(size_of.get(path, 0)) + 1
			path = Assemblies.parent_of(path)
	var by_whole: Dictionary = {}
	for n: int in count:
		var path: String = Assemblies.path_of(bricks[n])
		var whole: String = ""
		var inside: String = Assemblies.child_of(level, path)
		while not inside.is_empty():
			if int(size_of.get(inside, 0)) <= most:
				whole = inside
				break
			inside = Assemblies.child_of(inside, path)
		if not whole.is_empty():
			if not by_whole.has(whole):
				by_whole[whole] = []
			(by_whole[whole] as Array).append(n)
	for whole: String in by_whole:
		var members: Array = by_whole[whole]
		if _one_piece(members, held):
			for n: int in members:
				unit.join(members[0], n)
	var figure_part: Dictionary = {}
	for made: Instructions.Assembly in subs:
		# A sub-build the planner keeps whole by its boxes touching is kept
		# whole here when the joint graph has it in one piece too, or it is
		# a figure or a hose: in 10179-1 such sections were two pieces to
		# the build check (2026-10-17).
		var indices: Array = []
		for member: Instructions.Node2 in made.members:
			if index_of.has(member.id):
				indices.append(int(index_of[member.id]))
		if not made.figure and not made.whole and not _one_piece(indices, held):
			made.node = null
			continue
		var first: int = -1
		for member: Instructions.Node2 in made.members:
			if not index_of.has(member.id):
				continue
			var n: int = index_of[member.id]
			if first < 0:
				first = n
			else:
				unit.join(first, n)
			if made.figure:
				figure_part[n] = true
		made.node = null
	# A unit is a figure when figures are all it is: one sat in a cockpit
	# its author made is built with the cockpit.
	var unit_size: Dictionary = {}
	var unit_figures: Dictionary = {}
	var unit_at: Dictionary = {}
	for n: int in count:
		var r: int = unit.top(n)
		unit_size[r] = int(unit_size.get(r, 0)) + 1
		unit_at[r] = mini(int(unit_at.get(r, 0x7FFFFFFF)), position[n])
		if figure_part.has(n):
			unit_figures[r] = int(unit_figures.get(r, 0)) + 1
	var figures: Array = []
	var units: Array = []
	for r: int in unit_size:
		if int(unit_figures.get(r, 0)) == int(unit_size[r]):
			continue
		units.append(r)
	for n: int in count:
		var r: int = unit.top(n)
		if int(unit_figures.get(r, 0)) == int(unit_size[r]):
			figures.append(n)
	# In build order.
	units.sort_custom(func(x: int, y: int) -> bool:
		return int(unit_at[x]) < int(unit_at[y]) or (int(unit_at[x]) == int(unit_at[y]) and x < y))
	var rank: Dictionary = {}
	for k: int in units.size():
		rank[units[k]] = k
	# Each part's unit's rank (-1 for a figure's), and the parts of each
	# rank, read once: asked of every part at every cut and for every small
	# piece, they were 5 of Orthanc's 10 s (bigmodels2).
	var rank_of := PackedInt32Array()
	rank_of.resize(count)
	var parts_at: Array = []           ## rank -> its parts' indices
	parts_at.resize(units.size())
	for k: int in units.size():
		parts_at[k] = []
	for n: int in count:
		var r: Variant = rank.get(unit.top(n))
		rank_of[n] = -1 if r == null else int(r)
		if r != null:
			(parts_at[int(r)] as Array).append(n)
	var total: int = 0
	var before := PackedInt64Array()   ## parts in the units ranked before k
	before.resize(units.size() + 1)
	for k: int in units.size():
		before[k] = total
		total += int(unit_size[units[k]])
	before[units.size()] = total
	# What holds the units before a cut to those after it, at every cut.
	var across := PackedFloat64Array()
	across.resize(units.size() + 2)
	across.fill(0.0)
	for a: int in count:
		var ra: int = rank_of[a]
		if ra < 0:
			continue
		for b: int in held[a]:
			if b <= a:
				continue
			var rb: int = rank_of[b]
			if rb < 0 or ra == rb:
				continue
			across[mini(ra, rb) + 1] += float(held[a][b])
			across[maxi(ra, rb) + 1] -= float(held[a][b])
	var running: float = 0.0
	for k: int in across.size():
		running += across[k]
		across[k] = running
	# Cuts: near each bag's worth, where least holds.
	var share: float = float(total) / wanted
	var cuts: Array = [0]
	var start: int = 0
	while total - int(before[start]) > roundi(share * 1.5):
		var best: int = -1
		var best_cost: float = INF
		for k: int in range(start + 1, units.size()):
			var parts: int = int(before[k]) - int(before[start])
			if parts < roundi(share * 0.5):
				continue
			if parts > roundi(share * 1.6):
				break
			# Least held, and nearer a bag's worth when alike.
			var cost: float = across[k] + absf(parts - share) / share
			if cost < best_cost:
				best_cost = cost
				best = k
		if best < 0:
			break
		cuts.append(best)
		start = best
	cuts.append(units.size())

	# Each run, its pieces.
	var pieces: Array = []             ## each an Array of unit ranks
	var run_of: Array = []             ## piece -> the run it is in
	# One union for every run: a run joins only ranks of its own.
	var run := _Sets.new(units.size())
	for c: int in cuts.size() - 1:
		for ra: int in range(cuts[c], cuts[c + 1]):
			for a: int in parts_at[ra]:
				for b: int in held[a]:
					var rb: int = rank_of[b]
					if rb >= cuts[c] and rb < cuts[c + 1]:
						run.join(ra, rb)
		var by_top: Dictionary = {}
		for k: int in range(cuts[c], cuts[c + 1]):
			var top: int = run.top(k)
			if not by_top.has(top):
				by_top[top] = []
				pieces.append(by_top[top])
				run_of.append(c)
			(by_top[top] as Array).append(k)
	# A piece too small to be a section goes in with one it is held to: of
	# its own run, the one held most; else the last run before it, which it
	# stands on; else the first after. Into any other its section would
	# need one built after it. One held by nothing is loose.
	var piece_of: Dictionary = {}      ## unit rank -> piece
	var parts_in: Array = []
	for p: int in pieces.size():
		var parts: int = 0
		for k: int in pieces[p]:
			piece_of[k] = p
			parts += int(unit_size[units[k]])
		parts_in.append(parts)
	## A piece's parts' indices, in order, as they were read before.
	var parts_of_piece := func(p: int) -> Array:
		var out: Array = []
		for k: int in pieces[p]:
			out.append_array(parts_at[k])
		out.sort()
		return out
	var into: Array = []
	for p: int in pieces.size():
		into.append(p)
	var loose: Array = []
	var follow := func(p: int) -> int:
		while int(into[p]) != p:
			p = int(into[p])
		return p
	for p: int in pieces.size():
		if int(parts_in[p]) >= smallest:
			continue
		var pull: Dictionary = {}
		var own_parts: Array = parts_of_piece.call(p)
		for a: int in own_parts:
			for b: int in held[a]:
				var rb: int = rank_of[b]
				if rb < 0:
					continue
				var q: int = follow.call(int(piece_of[rb]))
				if q != p:
					pull[q] = float(pull.get(q, 0.0)) + float(held[a][b])
		# A part or two held by nothing the graph reads (a tile in clips, a
		# part whose joint it does not know): with what it rests on for
		# certain. Bigger ones, and any by a guess, stay loose: put with a
		# section by what their boxes touched, the build check found five of
		# 10179-1's in two pieces (2026-10-17).
		if pull.is_empty() and int(parts_in[p]) <= 2:
			for a: int in own_parts:
				for b: int in leans[a]:
					var rb: int = rank_of[b]
					if rb < 0:
						continue
					var q: int = follow.call(int(piece_of[rb]))
					if q != p:
						pull[q] = float(pull.get(q, 0.0)) + 0.5
		var best: int = -1
		var best_key: float = -INF
		for q: int in pull:
			var gap: int = int(run_of[q]) - int(run_of[p])
			# Its own run first, then the nearest before, then the nearest after;
			# the most held among equals.
			var key: float = (3000.0 if gap == 0 else 2000.0 + gap if gap < 0
				else 1000.0 - gap) * 1000000.0 + float(pull[q])
			if key > best_key:
				best_key = key
				best = q
		if best >= 0:
			into[p] = best
			parts_in[best] = int(parts_in[best]) + int(parts_in[p])
	# Each whole a section; one still too small is loose parts.
	var sections: Array = []
	var section_of: Dictionary = {}    ## piece it all went into -> section, or -1
	for p: int in pieces.size():
		var q: int = follow.call(p)
		if section_of.has(q):
			continue
		if int(parts_in[q]) < smallest:
			section_of[q] = -1
			continue
		section_of[q] = sections.size()
		sections.append([])
	for n: int in count:
		if rank_of[n] < 0:
			continue
		var s: int = int(section_of[follow.call(int(piece_of[rank_of[n]]))])
		if s < 0:
			loose.append(n)
		else:
			(sections[s] as Array).append(n)
	# In the order they are built: by where each begins.
	var first_at: Dictionary = {}
	for s: int in sections.size():
		var least: int = 0x7FFFFFFF
		for n: int in sections[s]:
			least = mini(least, position[n])
		first_at[s] = least
	var order: Array = range(sections.size())
	order.sort_custom(func(x: int, y: int) -> bool: return int(first_at[x]) < int(first_at[y]))
	var ordered: Array = []
	for s: int in order:
		if not (sections[s] as Array).is_empty():
			ordered.append(sections[s])
	# What each part needs first, as the planner has it, less what it only
	# guessed from a box touching or a height (Node2.weak).
	var needs: Dictionary = {}
	for node: Instructions.Node2 in nodes:
		if node.weak.is_empty():
			needs[node.id] = node.needs
			continue
		var sure := PackedInt64Array()
		for need: int in node.needs:
			if not need in node.weak:
				sure.append(need)
		needs[node.id] = sure
	return {"sections": ordered, "figures": figures, "loose": loose, "graph": graph,
		"index_of": index_of, "needs": needs}


## Whether [param members] (indices) are one piece by [param held].
static func _one_piece(members: Array, held: Array) -> bool:
	if members.size() < 2:
		return true
	var own: Dictionary = {}
	for n: int in members:
		own[n] = true
	var reached: Dictionary = {members[0]: true}
	var frontier: Array = [members[0]]
	while not frontier.is_empty():
		var at: int = frontier.pop_back()
		for b: int in held[at]:
			if own.has(b) and not reached.has(b):
				reached[b] = true
				frontier.append(b)
	return reached.size() == members.size()


## Disjoint sets over 0..n-1.
class _Sets extends RefCounted:
	var _up := PackedInt32Array()

	func _init(count: int) -> void:
		_up.resize(count)
		for n: int in count:
			_up[n] = n

	func top(n: int) -> int:
		while _up[n] != n:
			_up[n] = _up[_up[n]]
			n = _up[n]
		return n

	func join(a: int, b: int) -> void:
		var ra: int = top(a)
		var rb: int = top(b)
		if ra != rb:
			_up[maxi(ra, rb)] = mini(ra, rb)


## The way a section comes off: up off the studs it stands on when nothing
## stands on it, and otherwise out the side of the model it is on, from the
## middle of the rest to its own; the front when it is in the middle.
static func _way(away: Vector3, sits: bool, carries: bool) -> Vector3:
	if not carries and (sits or away.y > maxf(absf(away.x), absf(away.z))):
		return Vector3.UP
	if absf(away.x) < BrickLattice.STUD and absf(away.z) < BrickLattice.STUD:
		return Vector3(0, 0, 1)
	if absf(away.x) > absf(away.z):
		return Vector3(signf(away.x), 0, 0)
	return Vector3(0, 0, signf(away.z))


## What a builder calls it: where it is in the model ("Base", "Top", "Left
## side", "Front"), or the sub-assembly it already is.
func _name(made: Suggestion, box: AABB, whole: AABB, bricks: Array, members: Array,
		taken: Dictionary) -> String:
	# One sub-assembly the model has, whole: its own name.
	var paths: Dictionary = {}
	for n: int in members:
		paths[Assemblies.child_of(level, Assemblies.path_of(bricks[n]))] = true
	if paths.size() == 1 and not str(paths.keys()[0]).is_empty():
		var own: String = Assemblies.definition(Assemblies.leaf(str(paths.keys()[0])))
		# "subModel-48", as some files call every sub-model, says nothing.
		var numbered: bool = own.to_lower().replace(" ", "").replace("_", "").replace("-", "") \
			.trim_prefix("submodel").is_valid_int()
		if own.length() <= 40 and not numbered:
			return _unused(own, taken)
	var wide: float = maxf(whole.size.x * whole.size.z, 1.0)
	var footprint: float = box.size.x * box.size.z
	var centre: Vector3 = box.get_center() - whole.get_center()
	var reach: Vector3 = (whole.size * 0.5).max(Vector3.ONE)
	var off := Vector3(centre.x / reach.x, centre.y / reach.y, centre.z / reach.z)
	var word: String = "Section"
	if made.number == 1 and box.position.y <= whole.position.y + BrickLattice.PLATE \
			and footprint >= wide * 0.4:
		word = "Base"
	elif box.end.y >= whole.end.y - BrickLattice.PLATE and footprint >= wide * 0.35 \
			and box.position.y > whole.position.y + whole.size.y * 0.4:
		word = "Top"
	else:
		var most: float = maxf(absf(off.x), maxf(absf(off.y), absf(off.z)))
		if most < 0.25:
			word = "Middle" if made.number > 1 else "Base"
		elif absf(off.x) == most:
			word = "Right side" if off.x > 0.0 else "Left side"
		elif absf(off.z) == most:
			word = "Front" if off.z > 0.0 else "Back"
		else:
			word = "Upper part" if off.y > 0.0 else "Lower part"
	return _unused(word, taken)


static func _unused(word: String, taken: Dictionary) -> String:
	var name: String = word
	var n: int = 2
	while taken.has(name):
		name = "%s %d" % [word, n]
		n += 1
	taken[name] = true
	return name


func _bounds_of_indices(bricks: Array, members: Array) -> AABB:
	var out := AABB()
	var first: bool = true
	for n: int in members:
		var brick: BrickWorld.Brick = bricks[n]
		var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
		var box: AABB = brick.transform * info.bounds if info != null \
			else AABB(brick.transform.origin, Vector3.ZERO)
		out = box if first else out.merge(box)
		first = false
	return out


func bounds_of(ids: Variant) -> AABB:
	var out := AABB()
	var first: bool = true
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null:
			continue
		var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
		var box: AABB = brick.transform * info.bounds if info != null \
			else AABB(brick.transform.origin, Vector3.ZERO)
		out = box if first else out.merge(box)
		first = false
	return out


# -- changing the suggestion ------------------------------------------------------


## Rename a suggestion. The name is what the sub-assembly will be called.
func rename(number: int, wanted: String) -> String:
	var made: Suggestion = _numbered(number)
	var name: String = wanted.strip_edges().replace("/", "-").replace("#", "")
	if made == null or name.is_empty():
		return ""
	made.name = name
	suggested_changed.emit()
	return name


## Two suggestions as one: [param number] into [param into], or into the
## one it is joined to most when [param into] is 0.
func merge(number: int, into: int = 0) -> String:
	var made: Suggestion = _numbered(number)
	if made == null:
		return "no section %d" % number
	if into <= 0:
		into = _most_joined(made)
		if into <= 0:
			return "%s is joined to no other section" % made.name
	var other: Suggestion = _numbered(into)
	if other == null or other == made:
		return "no section %d to merge into" % into
	other.ids.append_array(made.ids)
	other.apart = other.apart and made.apart
	suggested.erase(made)
	_renumber()
	_rejoin()
	suggested_changed.emit()
	return "%s merged into %s" % [made.name, other.name]


## One suggestion as two, parted where it is held by least.
func split(number: int) -> String:
	var made: Suggestion = _numbered(number)
	if made == null:
		return "no section %d" % number
	if made.ids.size() < 4:
		return "%s is too small to split" % made.name
	var bricks: Array = []
	for brick_id: int in made.ids:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick != null:
			bricks.append(brick)
	var halves: Array = _two(bricks)
	if halves.size() < 2:
		return "%s does not come apart in two pieces" % made.name
	var at: int = suggested.find(made)
	var taken: Dictionary = {}
	for one: Suggestion in suggested:
		taken[one.name] = true
	made.ids = PackedInt64Array(halves[0])
	var other := Suggestion.new()
	other.level = made.level
	other.apart = made.apart
	other.ids = PackedInt64Array(halves[1])
	other.name = _unused(made.name, taken)
	suggested.insert(at + 1, other)
	_renumber()
	_rejoin()
	suggested_changed.emit()
	return "%s split into %s (%d parts) and %s (%d)" % [made.name, made.name,
		made.ids.size(), other.name, other.ids.size()]


## [param bricks] in two, cut as [method suggest] cuts a model: the first
## built, and the rest. Ids.
func _two(bricks: Array) -> Array:
	var cut: Dictionary = _cut(bricks, 2)
	var parts: Array = cut["sections"]
	if parts.size() < 2:
		return _halves(bricks)
	var out: Array = [[], []]
	for s: int in parts.size():
		for n: int in parts[s]:
			(out[0 if s == 0 else 1] as Array).append((bricks[n] as BrickWorld.Brick).id)
	for n: int in (cut["figures"] as Array) + (cut["loose"] as Array):
		(out[1] as Array).append((bricks[n] as BrickWorld.Brick).id)
	return out


## [param bricks] in two across their longest side, when the build order
## will not part them: a flat base of plates, whose upper courses are each
## held only to the course under them, came back whole. Each half is its
## biggest piece, what else is in it going to the other. Ids, lower first.
func _halves(bricks: Array) -> Array:
	if bricks.size() < 4:
		return []
	var graph: Dictionary = joint_graph(bricks)
	var count: int = bricks.size()
	var held: Array = []
	held.resize(count)
	var index_of: Dictionary = {}
	for n: int in count:
		held[n] = {}
		index_of[(bricks[n] as BrickWorld.Brick).id] = n
	for kind: String in ["studs", "links"]:
		for key: int in graph[kind]:
			var a: int = index_of[key >> 32]
			var b: int = index_of[key & 0xFFFFFFFF]
			held[a][b] = true
			held[b][a] = true
	var box: AABB = _bounds_of_indices(bricks, range(count))
	var axis: int = 0 if box.size.x >= box.size.z else 2
	if box.size.y > box.size[axis]:
		axis = 1
	var order: Array = range(count)
	order.sort_custom(func(x: int, y: int) -> bool:
		return (bricks[x] as BrickWorld.Brick).transform.origin[axis] \
			< (bricks[y] as BrickWorld.Brick).transform.origin[axis])
	var side := PackedInt32Array()
	side.resize(count)
	for k: int in count:
		side[order[k]] = 0 if k < count / 2 else 1
	for which: int in [0, 1]:
		var pieces: Array = []
		var seen: Dictionary = {}
		for n: int in count:
			if side[n] != which or seen.has(n):
				continue
			var piece: Array = [n]
			seen[n] = true
			var at: int = 0
			while at < piece.size():
				for b: int in held[piece[at]]:
					if side[b] == which and not seen.has(b):
						seen[b] = true
						piece.append(b)
				at += 1
			pieces.append(piece)
		pieces.sort_custom(func(x: Array, y: Array) -> bool: return x.size() > y.size())
		for extra: Array in pieces.slice(1):
			for n: int in extra:
				side[n] = 1 - which
	var out: Array = [[], []]
	for n: int in count:
		(out[side[n]] as Array).append((bricks[n] as BrickWorld.Brick).id)
	if (out[0] as Array).is_empty() or (out[1] as Array).is_empty():
		return []
	return out


func _numbered(number: int) -> Suggestion:
	for made: Suggestion in suggested:
		if made.number == number:
			return made
	return null


func _renumber() -> void:
	for n: int in suggested.size():
		suggested[n].number = n + 1


## The joints between suggestions again, after a merge or a split.
func _rejoin() -> void:
	var all: Array = []
	var section_of: Dictionary = {}
	for made: Suggestion in suggested:
		made.studs = 0
		made.links = 0
		made.onto = PackedInt32Array()
		for brick_id: int in made.ids:
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			if brick != null:
				all.append(brick)
				section_of[brick_id] = made
	var graph: Dictionary = joint_graph(all)
	for key: int in graph["studs"]:
		var a: Suggestion = section_of[key >> 32]
		var b: Suggestion = section_of[key & 0xFFFFFFFF]
		if a == b:
			continue
		# Held by its pin, axle, hinge or turntable, or seated ([method joins]).
		if (graph["overlapped"] as Dictionary).has(key):
			if not (graph["links"] as Dictionary).has(key):
				a.links += 1
				b.links += 1
			continue
		a.studs += int(graph["studs"][key])
		b.studs += int(graph["studs"][key])
		var low: int = int(graph["under"][key])
		var high: Suggestion = b if section_of[low] == a else a
		var below: Suggestion = a if high == b else b
		if not below.number in high.onto:
			high.onto.append(below.number)
	for key: int in graph["links"]:
		var a: Suggestion = section_of[key >> 32]
		var b: Suggestion = section_of[key & 0xFFFFFFFF]
		if a != b:
			a.links += 1
			b.links += 1
	for made: Suggestion in suggested:
		made.onto.sort()


## The suggestion [param made] is joined to by the most.
func _most_joined(made: Suggestion) -> int:
	var all: Array = []
	var section_of: Dictionary = {}
	for one: Suggestion in suggested:
		for brick_id: int in one.ids:
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			if brick != null:
				all.append(brick)
				section_of[brick_id] = one
	var graph: Dictionary = joint_graph(all)
	var held: Dictionary = {}
	for kind: String in ["studs", "links"]:
		for key: int in graph[kind]:
			var a: Suggestion = section_of[key >> 32]
			var b: Suggestion = section_of[key & 0xFFFFFFFF]
			if a == b or (a != made and b != made):
				continue
			var other: Suggestion = b if a == made else a
			held[other.number] = float(held.get(other.number, 0.0)) \
				+ (float(graph["studs"][key]) if kind == "studs" else Sections.link_holds(graph, key))
	var best: int = 0
	var most: float = 0.0
	for number: int in held:
		if float(held[number]) > most:
			most = float(held[number])
			best = number
	return best


## Make the suggestions sub-assemblies, as one undo step: all of them, or
## those numbered in [param numbers]. Each takes the name it was given;
## what is in a sub-assembly already goes inside it. Returns the paths made.
func accept(numbers: Array = []) -> PackedStringArray:
	var made_paths := PackedStringArray()
	var changes: Dictionary = {}
	var taken: Dictionary = {}
	for made: Suggestion in suggested:
		if not numbers.is_empty() and not made.number in numbers:
			continue
		var name: String = assemblies.unused_name(made.name)
		while taken.has(name):
			name = assemblies.unused_name(name + " %d" % (taken.size() + 1))
		taken[name] = true
		var path: String = Assemblies.join(made.level, name + "#1")
		made_paths.append(path)
		for brick_id: int in made.ids:
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			if brick == null or scenery.has(brick_id):
				continue
			var rest: String = Assemblies.path_of(brick).substr(made.level.length()).trim_prefix("/")
			changes[brick_id] = path if rest.is_empty() else path + "/" + rest
	if changes.is_empty():
		return PackedStringArray()
	# A copy split among sections is a copy in each, each numbered apart.
	var numbered: Dictionary = assemblies.numbered_apart(changes)
	builder.regroup(numbered, "made %d section%s of %s" % [made_paths.size(),
		"" if made_paths.size() == 1 else "s", Builder._many(numbered.size())],
		assemblies.wrapped(numbered, changes), assemblies.made_steps(made_paths))
	assemblies.no_copies_follow()
	var kept: Array[Suggestion] = []
	for made: Suggestion in suggested:
		if not numbers.is_empty() and not made.number in numbers:
			kept.append(made)
	suggested = kept
	_renumber()
	assemblies.changed.emit()
	suggested_changed.emit()
	return made_paths


## The model the suggestion was made for: one opened since has other parts.
var _made_in: int = -1
## What stopped the last [method _move] that moved nothing: [its part that
## could not go, what was in the way, how: "ground" (BrickLattice.BELOW_GROUND),
## "kept" (a part of another section out, whose place it is) or "standing"],
## or [] when it moved ([method _stopped_words]).
var _stopped: Array = []


## Put the suggestion away when the model it was made for is gone.
func forget_if_stale() -> void:
	if not suggested.is_empty() and world.generation() != _made_in:
		dismiss()


## Put the suggestion away, and let go of one still being worked out
## ([member _asked]): another model opened, or the person closed it.
func dismiss() -> void:
	_asked += 1
	suggested = []
	why_none = ""
	suggested_changed.emit()


# -- the sections there are -------------------------------------------------------


## The model's sections as they are: the sub-assemblies directly inside the
## one being edited (or the model), each with its parts.
func sections() -> Array:
	var at: String = _level()
	var found: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		var child: String = Assemblies.child_of(at, Assemblies.path_of(brick))
		if child.is_empty():
			continue
		# An Array: a packed one taken out of a dictionary is a copy, and
		# what was appended to it went nowhere (the exploded view drew
		# nothing apart, 2026-10-16).
		if not found.has(child):
			found[child] = []
		(found[child] as Array).append(brick.id)
	var out: Array = []
	for path: String in found:
		out.append({"path": path, "ids": PackedInt64Array(found[path])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["path"]).naturalnocasecmp_to(str(b["path"])) < 0)
	return out


## A sub-assembly by what a person or a session calls it: its path, its
## label ("Wing (copy 2)"), or its name; "" when there is none.
func find_section(asked: String) -> String:
	var wanted: String = asked.strip_edges()
	if wanted.is_empty():
		return ""
	var by_name: String = ""
	for path: String in assemblies.paths():
		if path == wanted:
			return path
		if Assemblies.label(path).to_lower() == wanted.to_lower() \
				or Assemblies.numbered(path).to_lower() == wanted.to_lower():
			return path
		if by_name.is_empty() and Assemblies.definition(Assemblies.leaf(path)).to_lower() \
				== wanted.to_lower():
			by_name = path
	return by_name


# -- what joins a section to the rest -----------------------------------------------


## What holds [param ids] to the rest of the model: {"on": rest id -> studs
## it stands on, "carries": rest id -> studs standing on it, "links": rest
## id -> pins, axles, clips and hinges, "studs", "pins"}. The studs are read
## as the suggestion reads them (Stability.stud_joints), over the section and
## every part beside it: two parts whose covers overlap, a pin in a beam or
## two turned plates side by side, are not stood on each other, and a stud
## pointing sideways holds what is on it: the part with the studs carries.
## A pair the lift reads only across covers that overlap, with no stud's tip
## in either (stud_joints' "overlapped"), is held by its pin, axle, hinge or
## turntable, or seated, as Balance weighs it: one joint of "links", not
## studs. Read as studs, a turntable held its top on 342 of them. So is a
## part seated in another (stud_joints' "seated" but "beside"), a stick in
## its socket, and a pair one stud joins into a part turned to it ("pivots"),
## which turns on it: 6753-1's steering wheel stood on 9 studs, two of them
## the hinges' bases' under its plate laid at 30 degrees, and its stick in
## the socket on the plate was joined by nothing.
func joins(ids: Dictionary) -> Dictionary:
	var lattice: BrickLattice = builder.lattice
	var bricks: Array = []
	var beside: Dictionary = {}
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		var bound: PackedInt32Array = BrickLattice._bound_of(lattice.boxes_of(brick_id))
		if brick == null or bound.is_empty():
			continue
		bricks.append(brick)
		for n: int in 3:
			bound[n] -= 1
			bound[n + 3] += 1
		for other: int in lattice.near_bounds(bound, brick_id):
			if not ids.has(other) and not scenery.has(other):
				beside[other] = true
	for other: int in beside:
		var brick: BrickWorld.Brick = world.get_brick(other)
		if brick != null:
			bricks.append(brick)
	var judge := Stability.new()
	judge.library = library
	judge.lattice = lattice
	var contacts: Dictionary = judge.contacts(bricks)
	var joints: Dictionary = Stability.stud_joints(contacts, library, lattice)
	var touching: Dictionary = Stability.beside(contacts, library, lattice)
	var under: Dictionary = joints["under"]
	var on: Dictionary = {}
	var carries: Dictionary = {}
	var studs: int = 0
	var overlapped: Array = []
	for key: int in joints["studs"]:
		var one: int = key >> 32
		var other: int = key & 0xFFFFFFFF
		if ids.has(one) == ids.has(other):
			continue
		if (joints["overlapped"] as Dictionary).has(key) or (joints["pivots"] as Dictionary).has(key):
			overlapped.append(key)
			continue
		var theirs: int = other if ids.has(one) else one
		var count: int = int(joints["studs"][key])
		var into: Dictionary = carries if ids.has(int(under[key])) else on
		into[theirs] = int(into.get(theirs, 0)) + count
		studs += count
	for key: int in joints["seated"]:
		if not touching.has(key) and ids.has(key >> 32) != ids.has(key & 0xFFFFFFFF):
			overlapped.append(key)
	# Pins, axles and clips, between it and what is near it.
	var box: AABB = bounds_of(ids.keys()).grow(BrickLattice.STUD)
	var near: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		if ids.has(brick.id):
			near.append(brick)
			continue
		var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
		if info != null and box.intersects(brick.transform * info.bounds):
			near.append(brick)
	var links: Dictionary = {}
	var seen: Dictionary = {}
	for held: Dictionary in _held_otherwise(near):
		for one: Variant in held:
			for other: Variant in held[one]:
				var a: int = int(one)
				var b: int = int(other)
				if ids.has(a) == ids.has(b):
					continue
				var key: int = _pair(a, b)
				if seen.has(key):
					continue
				seen[key] = true
				var theirs: int = b if ids.has(a) else a
				links[theirs] = int(links.get(theirs, 0)) + 1
	# Held by its pin, axle, hinge or turntable, as read just now, seated, or
	# on one stud it turns on.
	for key: int in overlapped:
		if seen.has(key):
			continue
		seen[key] = true
		var theirs: int = (key & 0xFFFFFFFF) if ids.has(key >> 32) else key >> 32
		links[theirs] = int(links.get(theirs, 0)) + 1
	return {"on": on, "carries": carries, "links": links, "studs": studs,
		"pins": seen.size()}


## The way [param ids] come off the model (a unit vector on an axis).
func way_off(ids: Dictionary, held: Dictionary = {}) -> Vector3:
	if held.is_empty():
		held = joins(ids)
	var box: AABB = bounds_of(ids.keys())
	var from: Vector3 = _rest_bounds(ids).get_center()
	return _way(box.get_center() - from, not (held["on"] as Dictionary).is_empty(),
		not (held["carries"] as Dictionary).is_empty())


## Everything of the model but [param ids] (and the baseplate).
func _rest_bounds(ids: Dictionary) -> AABB:
	var rest: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if not ids.has(brick.id) and not scenery.has(brick.id):
			rest.append(brick.id)
	return bounds_of(rest)


# -- breaking out and putting back ----------------------------------------------


## The record of the section broken out that [param path] is (or holds the
## parts of), as [path it is kept under, record]; [] when it is not out.
func out_record(path: String) -> Array:
	if world.broken_out.has(path):
		return [path, world.broken_out[path]]
	var ids: PackedInt64Array = assemblies.ids_under(path)
	for kept: String in world.broken_out:
		var home: Dictionary = (world.broken_out[kept] as Dictionary).get("home", {})
		for brick_id: int in ids:
			if home.has(brick_id):
				return [kept, world.broken_out[kept]]
	return []


## Pull the section at [param path] away from the model the way it comes
## off, as one undo step. {"ok", "words", "offset", "bounds"}.
func break_out(path: String, words_name: String = "") -> Dictionary:
	var name: String = words_name if not words_name.is_empty() else Assemblies.label(path)
	if path.is_empty():
		return {"ok": false, "words": "choose a section (a sub-assembly) to break out"}
	return _break_out(path, assemblies.ids_under(path), name)


## Any parts pulled away the same way, a selection that is no sub-assembly
## among them: what a part dragged off its studs is offered (grab). Kept
## under "#parts:" and its first part's number; [method put_back] with
## the key the answer gives ("key") puts them back.
func break_out_parts(ids: PackedInt64Array, words_name: String = "the parts") -> Dictionary:
	if ids.is_empty():
		return {"ok": false, "words": "nothing to break out"}
	var first: int = ids[0]
	for brick_id: int in ids:
		first = mini(first, brick_id)
	return _break_out("#parts:%d" % first, ids, words_name)


func _break_out(path: String, ids: PackedInt64Array, name: String) -> Dictionary:
	if not out_record(path).is_empty():
		return {"ok": false, "words": "%s is broken out already" % name}
	if ids.is_empty():
		return {"ok": false, "words": "no section %s" % name}
	# A copy inside another with copies: moving it would rebuild the others.
	var up: String = Assemblies.parent_of(path)
	while not up.is_empty():
		if not assemblies.copies_of(up).is_empty():
			return {"ok": false, "words": ("%s is inside %s, which has other copies: make "
				% [name, Assemblies.label(up)] + "that copy unique first")}
		up = Assemblies.parent_of(up)
	var own: Dictionary = {}
	for brick_id: int in ids:
		own[brick_id] = true
	var way: Vector3 = way_off(own)
	var box: AABB = bounds_of(ids)
	var rest: AABB = _rest_bounds(own)
	var step: float = BrickLattice.BRICK if way.y != 0.0 else BrickLattice.STUD
	var reach: float
	if way.y > 0.0:
		reach = rest.end.y - box.position.y + CLEAR_UP
	elif way.x > 0.0:
		reach = rest.end.x - box.position.x + CLEAR_SIDE
	elif way.x < 0.0:
		reach = box.end.x - rest.position.x + CLEAR_SIDE
	elif way.z > 0.0:
		reach = rest.end.z - box.position.z + CLEAR_SIDE
	else:
		reach = box.end.z - rest.position.z + CLEAR_SIDE
	reach = maxf(ceilf(reach / step), 1.0) * step
	var home: Dictionary = {}
	for brick_id: int in ids:
		home[brick_id] = world.get_brick(brick_id).transform
	# What its parts overlap where they stand, as parts at a joint do: a
	# stud in a tube, a pin in its hole. Going back, it may meet those
	# again and nothing else.
	var touching: Dictionary = {}
	for brick_id: int in ids:
		for other: int in builder.lattice.blockers_boxes(builder.lattice.boxes_of(brick_id),
				brick_id):
			if not own.has(other):
				touching[other] = true
	_touching_out(own, box, touching)
	for _try: int in 12:
		var offset: Vector3 = way * reach
		var targets: Dictionary = {}
		for brick_id: int in ids:
			targets[brick_id] = (home[brick_id] as Transform3D).translated(offset)
		var record: Dictionary = {"offset": offset, "home": home, "touching": touching}
		var moved: int = _move(targets, "broke out %s" % name,
			{"undo": "sectionout", "path": path, "record": null}, path, record)
		if moved > 0:
			return {"ok": true, "words": "broke %s out, %s %s" % [name,
				_distance(reach, way), way_words(way)], "offset": offset,
				"bounds": bounds_of(ids), "key": path}
		reach += step
	return {"ok": false, "words": "nowhere clear to pull %s out to" % name}


## Into [param touching], the parts of each section out already that [param
## own] (a section about to go out, standing home, inside [param box]) meet
## in the model as built: each where it goes back to (BrickWorld.home_of),
## where the lattice holds nothing of it while it is away. Put back first,
## such a part is built where this one goes, its studs in this one's tubes,
## and this one goes back to meet it. Read from the lattice alone, 21016-1's
## Middle, out after Base, was refused "something was built where Middle
## goes" once Base was back, when nothing but Base was (sectrev2 N2).
func _touching_out(own: Dictionary, box: AABB, touching: Dictionary) -> void:
	var lattice: BrickLattice = builder.lattice
	var near: AABB = box.grow(BrickLattice.CELL)
	for kept: String in world.broken_out:
		var theirs: Dictionary = {}
		for brick_id: int in assemblies.ids_under(kept):
			theirs[brick_id] = true
		for brick_id: int in ((world.broken_out[kept] as Dictionary).get("home", {}) as Dictionary):
			theirs[brick_id] = true
		for brick_id: int in theirs:
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			if brick == null or own.has(brick_id) or touching.has(brick_id):
				continue
			var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
			var home: Transform3D = world.home_of(brick)
			if info == null or not near.intersects(home * info.bounds):
				continue
			var cover: PackedInt32Array = lattice.boxes_of(brick_id)
			var cells: Variant = Builder._cells_moved(brick.transform, home)
			var packed: PackedInt32Array = BrickLattice.moved_by(cover, cells) \
				if cells != null and not cover.is_empty() \
				else builder.boxes_for(library.mesh_for(brick.part_id), home)
			for other: int in lattice.blockers_boxes(packed, brick_id):
				if own.has(other):
					touching[brick_id] = true
					break


static func _distance(reach: float, way: Vector3) -> String:
	if way.y != 0.0:
		var bricks: int = roundi(reach / BrickLattice.BRICK)
		return Language.count(bricks, "%d brick", "%d bricks") % bricks
	var studs: int = roundi(reach / BrickLattice.STUD)
	return Counted.of(studs, "stud")


## Put the section at [param path] back where it was pulled from, as one
## undo step. {"ok", "words"}.
func put_back(path: String, words_name: String = "") -> Dictionary:
	var found: Array = out_record(path)
	var name: String = words_name if not words_name.is_empty() else Assemblies.label(path)
	if found.is_empty():
		return {"ok": false, "words": "%s is not broken out" % name}
	var kept: String = found[0]
	var record: Dictionary = found[1]
	var targets: Dictionary = {}
	var ids: Dictionary = {}
	for brick_id: int in assemblies.ids_under(kept):
		ids[brick_id] = true
	for brick_id: int in (record.get("home", {}) as Dictionary):
		if world.get_brick(brick_id) != null:
			ids[brick_id] = true
	for brick_id: int in ids:
		targets[brick_id] = BrickWorld.home_for(world.get_brick(brick_id).transform, record, brick_id)
	var moved: int = _move(targets, "put %s back" % name,
		{"undo": "sectionout", "path": kept, "record": record}, kept, null,
		record.get("touching", {}))
	if moved == 0 and not targets.is_empty():
		return {"ok": false, "words": _stopped_words(name)}
	return {"ok": true, "words": "put %s back" % name}


## Why the last [method _move] moved nothing, for the section called
## [param name] going back, naming what is in the way ([member _stopped]).
## Every refusal said "something was built where Tower goes", and a part of
## Tower's own going back under the floor was named as something built there
## (sgrev F3).
func _stopped_words(name: String) -> String:
	if _stopped.size() < 3:
		return "something was built where %s goes: move it, then put it back" % name
	var mine: String = _named(int(_stopped[0]))
	var other: int = int(_stopped[1])
	match str(_stopped[2]):
		"ground":
			return "%s of %s would go back below the ground: move it up, then put %s back" \
				% [mine, name, name]
		"kept":
			var whose: String = str(world.out_parts().get(other, ""))
			var theirs: String = Assemblies.label(whose) if not whose.is_empty() else "another section"
			return "%s of %s would go back where %s of %s goes: put %s back first" \
				% [mine, name, _named(other), theirs, theirs]
	return "%s was built where %s goes: move it, then put %s back" % [_named(other), name, name]


## A part's kind and number in words: "the Brick 1 x 2 (#6)".
func _named(brick_id: int) -> String:
	return builder._named(brick_id)


## Move bricks to [param targets] (id -> Transform3D) as one step of the
## history with [param state] (the sectionout step that undoes it), and set
## the section's record to [param record] (null: not out). None move when
## any would run into something or through the floor. How many moved; when
## none, what stopped them in [member _stopped].
func _move(targets: Dictionary, words: String, state: Dictionary, path: String,
		record: Variant, allowed: Dictionary = {}) -> int:
	return ModelDocument.edit_world(world, "sections",
		_move_now.bind(targets, words, state, path, record, allowed))


func _move_now(targets: Dictionary, words: String, state: Dictionary, path: String,
		record: Variant, allowed: Dictionary) -> int:
	_stopped = []
	var lattice: BrickLattice = builder.lattice
	var was: Dictionary = {}
	var covers: Dictionary = {}
	for brick_id: int in targets:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null:
			continue
		was[brick_id] = brick.transform
		covers[brick_id] = lattice.cover_of(brick_id)
		lattice.release(brick_id)
	var landing: Dictionary = {}
	var blocked: bool = false
	for brick_id: int in was:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		var to: Transform3D = targets[brick_id]
		var cells: Variant = Builder._cells_moved(brick.transform, to)
		var cover: Array = covers[brick_id]
		var shifted: bool = cells != null and not (cover[0] as PackedInt32Array).is_empty()
		var packed: PackedInt32Array = BrickLattice.moved_by(cover[0], cells) if shifted \
			else builder.boxes_for(library.mesh_for(brick.part_id), to)
		var n: int = 1
		while n < packed.size():
			if packed[n] < Builder.GROUND_CELL:
				blocked = true
				break
			n += 6
		if blocked:
			_stopped = [brick_id, BrickLattice.BELOW_GROUND, "ground"]
			break
		# Where another section out goes back to is kept for it
		# (BrickLattice.kept_met), but what this one met there as built: the
		# one entered's too, these boxes going with no section but their own
		# ([param joins] ""). Not asked where they go back to: they are a
		# section's own, going out or back.
		var kept: PackedInt64Array = lattice.kept_met(packed, 0, allowed, "")
		var standing: PackedInt64Array = lattice.blockers_boxes(packed, 0, allowed) \
			if kept.is_empty() else PackedInt64Array()
		if not kept.is_empty() or not standing.is_empty():
			_stopped = [brick_id, kept[0], "kept"] if not kept.is_empty() \
				else [brick_id, standing[0], "standing"]
			blocked = true
			break
		landing[brick_id] = [to, packed, shifted, cells]
	if blocked:
		for brick_id: int in was:
			var cover: Array = covers[brick_id]
			if not (cover[0] as PackedInt32Array).is_empty():
				lattice.occupy_moved(brick_id, cover, Vector3i.ZERO)
			else:
				lattice.occupy_boxes(brick_id, builder.boxes_for(
					library.mesh_for(world.get_brick(brick_id).part_id), was[brick_id]))
		return 0
	var steps: Array = []
	for brick_id: int in landing:
		var land: Array = landing[brick_id]
		steps.append({"undo": "move", "brick": brick_id, "transform": was[brick_id]})
		world.move_brick(brick_id, land[0])
		if bool(land[2]):
			lattice.occupy_moved(brick_id, covers[brick_id], land[3])
		else:
			lattice.occupy_boxes(brick_id, land[1])
	if record is Dictionary:
		world.broken_out[path] = record
	else:
		world.broken_out.erase(path)
	steps.append(state)
	builder.record(steps, words)
	# The frames its copies' lights and views are in go with it in this
	# step (Assemblies.frames_carried), not in the follow the window runs
	# after an edit (ModelStore.looks_follow_edit), which runs once for the
	# newest step only: of two sections moved before it ran (Put back all,
	# its MCP call, two broken out at once), the first one's frames stayed
	# where they were, and cf3_cars' wing.ldr light and view were written
	# 180 LDU off, Car#1's offset brought in (sectrev2 N1, live too).
	# Each part slid, never turned (out, back, or back by the offset after
	# a turn of its own), read as the slide and not as now * was⁻¹, which
	# differs part to part in the fifth decimal on turned parts.
	var moves: Dictionary = {}
	for brick_id: int in landing:
		moves[brick_id] = Transform3D(Basis.IDENTITY, ((landing[brick_id] as Array)[0]
			as Transform3D).origin - (was[brick_id] as Transform3D).origin)
	Assemblies.frames_carried(builder, moves)
	builder.last_step()[Assemblies.FRAMES_CARRIED] = true
	# The section moved whole: no part's shape changed, and no copy of a
	# sub-model is built again for it. One split between sections (a file's
	# unlike copies, 10179-1) had its other copy rebuilt, 10 parts swapped,
	# and the section could not go back (2026-10-17).
	assemblies.no_copies_follow()
	return landing.size()


# -- the exploded view ------------------------------------------------------------


## Where each section is drawn in the exploded view, apart: brick id ->
## Transform3D, for BrickWorld.set_drawn. [param share] 0 is together and 1
## all the way apart. [param groups] is Array of {ids}; the sections there
## are when empty, or the suggestion when there are none.
func exploded(share: float, groups: Array = []) -> Dictionary:
	if groups.is_empty():
		groups = explode_groups()
	var all: Dictionary = {}
	for group: Dictionary in groups:
		for brick_id: int in group["ids"]:
			all[brick_id] = true
	var whole: AABB = bounds_of(all.keys())
	var centre: Vector3 = whole.get_center()
	# Each lifted by where it is in the stack, lowest least, as a drawing
	# of a build takes it apart, and spread out from the middle across:
	# drawn along its way off alone, Sungnyemun's base and walls both went
	# to the front, one over the other.
	var boxes: Array = []
	for group: Dictionary in groups:
		boxes.append(bounds_of(group["ids"]))
	var order: Array = range(groups.size())
	order.sort_custom(func(x: int, y: int) -> bool:
		var bx: AABB = boxes[x]
		var by: AABB = boxes[y]
		if not is_equal_approx(bx.position.y, by.position.y):
			return bx.position.y < by.position.y
		return bx.get_center().y < by.get_center().y)
	var rise: float = whole.size.y * 0.6 + BrickLattice.BRICK * mini(groups.size(), 6)
	var placed: Dictionary = {}
	for k: int in order.size():
		var group: Dictionary = groups[order[k]]
		var box: AABB = boxes[order[k]]
		var lift: float = rise * k / maxf(order.size() - 1, 1.0)
		var across: Vector3 = (box.get_center() - centre) * Vector3(0.45, 0.0, 0.45)
		var shift := Vector3(snappedf(across.x, 2.0), snappedf(lift, 2.0),
			snappedf(across.z, 2.0)) * share
		for brick_id: int in group["ids"]:
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			if brick != null:
				placed[brick_id] = brick.transform.translated(shift)
	return placed


## What the exploded view takes apart: the sections there are, when there
## are two or more; the suggested ones otherwise.
func explode_groups() -> Array:
	var made: Array = sections()
	if made.size() >= 2:
		return made
	var out: Array = []
	for one: Suggestion in suggested:
		out.append({"ids": one.ids, "way": one.way, "name": one.name})
	return out


# -- weighing one alone -------------------------------------------------------------


## A section on its own, in numbers: {"name", "parts" (as the parts list
## counts them), "lots", "grams", "weight", "pieces" (by the joint graph:
## 1 holds together), "stands", "balance" (words), "margin", "joins"
## ({"studs", "pins", "parts"}), "load" (words), "steps", "lots_list"}.
func evaluate(ids: PackedInt64Array, name: String = "") -> Dictionary:
	var own: Dictionary = {}
	var bricks: Array = []
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick != null and not scenery.has(brick_id):
			own[brick_id] = true
			bricks.append(brick)
	var out: Dictionary = {"name": name, "parts": 0}
	if bricks.is_empty():
		return out
	var rest: Dictionary = scenery.duplicate()
	for brick: BrickWorld.Brick in world.bricks():
		if not own.has(brick.id):
			rest[brick.id] = true
	var stock: Inventory = Inventory.of(world, library, rest)
	out["parts"] = Inventory.pieces_in(world, library, rest)
	out["lots"] = stock.lots.size()
	out["grams"] = stock.grams
	out["weight"] = stock.weight()
	var listed: Array = []
	for lot: Inventory.Lot in stock.lots:
		listed.append({"count": lot.count, "part": lot.part_id, "name": lot.name,
			"colour": lot.color_name})
	out["lots_list"] = listed
	# One piece, by the joint graph.
	var graph: Dictionary = joint_graph(bricks)
	out["pieces"] = _pieces(bricks, graph)
	# Whether it stands, built on its own: on its own lowest parts.
	var judge := Balance.new()
	judge.library = library
	judge.lattice = builder.lattice
	var balance: Balance.Report = judge.measure(bricks)
	out["stands"] = balance.stands()
	out["margin"] = balance.margin
	out["balance"] = balance.words()
	# What joins it to the rest, and what that carries.
	var held: Dictionary = joins(own)
	var joined: Dictionary = {}
	for kind: String in ["on", "carries", "links"]:
		for other: int in held[kind]:
			joined[other] = true
	out["joins"] = {"studs": int(held["studs"]), "pins": int(held["pins"]),
		"parts": joined.size()}
	out["way"] = way_words(way_off(own, held))
	# What its joints carry: what it stands on takes its weight pressing
	# down; one it hangs from pulls, which a stud holds 80 g of at the
	# working load (Stability); on the ground, it carries the rest.
	var on_studs: int = 0
	for other: int in held["on"]:
		on_studs += int(held["on"][other])
	var under_studs: int = 0
	for other: int in held["carries"]:
		under_studs += int(held["carries"][other])
	var pins: int = int(held["pins"])
	var lowest: float = INF
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id):
			var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
			if info != null:
				lowest = minf(lowest, (brick.transform * info.bounds).position.y)
	var grounded: bool = bounds_of(own.keys()).position.y <= lowest + 1.0
	var hold: float = under_studs * Stability.GRAMS_PER_STUD
	if joined.is_empty():
		out["load"] = "it touches nothing else of the model"
	elif grounded:
		out["load"] = "it stands on the ground and carries the rest on %d stud%s%s" % [
			under_studs, "" if under_studs == 1 else "s",
			"" if on_studs == 0 else ", standing on %d of its own" % on_studs]
	elif on_studs > 0:
		out["load"] = "it stands on %d stud%s of the rest: %s pressing down on them" % [
			on_studs, "" if on_studs == 1 else "s", stock.weight()]
	elif under_studs > 0:
		out["load"] = ("it hangs from %d stud%s of the rest: %s on studs that hold %.0f g at "
			% [under_studs, "" if under_studs == 1 else "s", stock.weight(), hold]
			+ "the working load (%s)" % ("they carry it" if stock.grams <= hold
				else "too heavy for them: %.1fx" % (stock.grams / maxf(hold, 1.0))))
	else:
		out["load"] = "it is held by %d pin, axle or clip joint%s alone, %s on them" % [
			pins, "" if pins == 1 else "s", stock.weight()]
	# Its own steps, as the booklet would build it alone.
	var steps: Array = Instructions.plan(world, library, rest)
	out["steps"] = steps.size()
	return out


## How many pieces [param bricks] are in, by [param graph].
static func _pieces(bricks: Array, graph: Dictionary) -> int:
	var root: Dictionary = {}
	for brick: BrickWorld.Brick in bricks:
		root[brick.id] = brick.id
	var find := func(x: int) -> int:
		while int(root[x]) != x:
			root[x] = root[root[x]]
			x = root[x]
		return x
	for kind: String in ["studs", "links"]:
		for key: int in graph[kind]:
			var a: int = find.call(key >> 32)
			var b: int = find.call(key & 0xFFFFFFFF)
			if a != b:
				root[a] = b
	var tops: Dictionary = {}
	for brick: BrickWorld.Brick in bricks:
		tops[find.call(brick.id)] = true
	return tops.size()


## The section in words, as the window and a session read it.
static func evaluation_words(made: Dictionary) -> String:
	if int(made.get("parts", 0)) == 0:
		return "%s has no parts" % str(made.get("name", "It"))
	var lines := PackedStringArray()
	lines.append("%s: %d part%s in %d lot%s, %s." % [str(made["name"]), int(made["parts"]),
		"" if int(made["parts"]) == 1 else "s", int(made["lots"]),
		"" if int(made["lots"]) == 1 else "s", str(made["weight"])])
	var pieces: int = int(made.get("check_pieces", made["pieces"]))
	lines.append("Holds together: %s." % ("yes, one piece" if pieces == 1
		else "no, it is %d pieces" % pieces))
	if made.has("check"):
		lines.append("Build check alone: %s." % str(made["check"]))
	lines.append("Built on its own: %s" % str(made["balance"]))
	var joins: Dictionary = made["joins"]
	lines.append("Joined to the rest by %s, to %d part%s; it comes off %s." % [
		joins_words(int(joins["studs"]), int(joins["pins"])), int(joins["parts"]),
		"" if int(joins["parts"]) == 1 else "s", str(made["way"])])
	lines.append("Load: %s." % str(made["load"]))
	lines.append("Its own steps: %d, as the booklet would build it alone." % int(made["steps"]))
	return "\n".join(lines)
