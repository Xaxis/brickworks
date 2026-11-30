## The build steps a model's author gave it, and changing them.
##
## A model made in Studio, LDCad, LeoCAD or Bricksmith is divided into
## steps by its designer, with "0 STEP" lines, and a sub-model has steps
## of its own: the window built in three, then put on in step 9. Brickworks
## read those lines and dropped them, and wrote its own worked-out order
## over them on save, so opening somebody's model and saving it threw away
## the booklet they had made.
##
## Each part keeps its step within its own sub-model (BrickWorld.Brick.step)
## and each copy of a sub-model the step it is put on in, within the one
## that places it (BrickWorld.unit_steps). A step is therefore named by
## where it is — a "section", the sub-model's path, "" for the model — and
## its number there. The edits here change those numbers, one undo each
## (Builder.record), and leave every section numbered 0, 1, 2… with no gaps.
##
## A copy whose unit step is [constant IN_PARENT] is built in the steps of
## the sub-model that places it, its parts numbered among that one's: the
## section of its parts is that one's ([method home]). The castle's towers
## and walls go up together, a course of each in turn, and the order a
## person was shown could not be kept by sub-models built whole, each in
## steps of its own (stepskeep).
class_name AuthorSteps
extends RefCounted

## The unit step of a copy built in the steps of the one that places it.
## In the file its parts are written in that one's steps, each run of them
## after a line naming the copy ("0 !BRICKWORKS IN tower#1", LdrModel.IN_META),
## so every LDraw reader builds them in the order shown, and this app reads
## the copy back as it was.
const IN_PARENT := LdrModel.IN_PARENT


## The section the parts directly in [param path] are stepped in: its own,
## or for a copy built in its parent's steps ([constant IN_PARENT]), the
## nearest one round it that has steps of its own. With [param units], as
## those say (numbers_from_plan's, before they are the model's).
static func home(world: BrickWorld, path: String, units: Variant = null) -> String:
	var steps: Dictionary = world.unit_steps if units == null else units
	if steps.is_empty():
		return path
	while not path.is_empty() and int(steps.get(path, -1)) == IN_PARENT:
		path = Assemblies.parent_of(path)
	return path


## Whether the copy at [param path] is built in its parent's steps.
static func in_parent(world: BrickWorld, path: String, units: Variant = null) -> bool:
	return int((world.unit_steps if units == null else units).get(path, -1)) == IN_PARENT


## How many of [param path]'s copies are built in steps of their own, the
## outermost first: the levels of its key ([method key_of]).
static func levels(world: BrickWorld, path: String, units: Variant = null) -> int:
	var count: int = 0
	var at: String = ""
	for segment: String in Assemblies.segments(path):
		at = Assemblies.join(at, segment)
		if not in_parent(world, at, units):
			count += 1
	return count


## Whether any part of the model has a step its author gave it. Then the
## timeline and the booklet follow the author's steps, and saving keeps them.
static func any(world: BrickWorld, skip: Dictionary = {}) -> bool:
	for brick: BrickWorld.Brick in world.bricks():
		if brick.step >= 0 and not skip.has(brick.id):
			return true
	return false


## The lowest step of any part under each sub-model's path, at any depth:
## the step a sub-assembly made by hand from stepped parts goes on in,
## until it is given one.
static func lowest_under(world: BrickWorld, skip: Dictionary = {}) -> Dictionary:
	var by_path: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if brick.step < 0 or skip.has(brick.id):
			continue
		var path: String = Assemblies.path_of(brick)
		by_path[path] = mini(int(by_path.get(path, brick.step)), brick.step)
	return _up_paths(by_path)


## Each of [param by_path]'s numbers (a part's path -> the least of its
## parts') taken up to every path above it, the least of them: walked once
## a path, not once a part. Walked once a part, the three readings of the
## model each step edit makes were most of what it did on the Wizard's
## Tower (race244).
static func _up_paths(by_path: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for leaf: String in by_path:
		var least: int = by_path[leaf]
		var path: String = ""
		for segment: String in Assemblies.segments(leaf):
			path = Assemblies.join(path, segment)
			out[path] = mini(int(out.get(path, least)), least)
	return out


## The first part under each sub-model's path, at any depth, by id: where
## the file places it among the copies its step places, since a model is
## read in the order its file lists it.
static func first_under(world: BrickWorld, skip: Dictionary = {}) -> Dictionary:
	var by_path: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if skip.has(brick.id):
			continue
		var path: String = Assemblies.path_of(brick)
		by_path[path] = mini(int(by_path.get(path, brick.id)), brick.id)
	return _up_paths(by_path)


## The step the copy at [param path] goes on in, within its parent: as
## set, else as its parts suggest, else -1, none. With [param units], as
## those say (numbers_from_plan's, before they are the model's).
static func unit_step(world: BrickWorld, path: String, lowest: Dictionary,
		units: Variant = null) -> int:
	if units != null:
		return int((units as Dictionary).get(path, -1))
	if world.unit_steps.has(path):
		return int(world.unit_steps[path])
	return int(lowest.get(path, -1))


## Where a step comes in the whole build, to sort by: at each level the
## step the copy is put on in and where that step places it ([param first],
## first_under), then the step itself. Within one step of a section, the
## sub-models it puts on come before its own parts (even, then odd), since
## they are built first and then put on; and each is built whole before the
## next. With the step alone, five buildings one step places went up a step
## of each in turn: the first course of every one, then the second. A copy
## built in its parent's steps is no level of its own.
static func key_of(world: BrickWorld, section: String, step: int,
		lowest: Dictionary, first: Dictionary = {}, units: Variant = null) -> Array:
	var key: Array = []
	var path: String = ""
	for segment: String in Assemblies.segments(section):
		path = Assemblies.join(path, segment)
		if in_parent(world, path, units):
			continue
		key.append(2 * maxi(unit_step(world, path, lowest, units), 0))
		key.append(int(first.get(path, 0)))
	key.append(2 * step + 1)
	return key


static func before(a: Array, b: Array) -> bool:
	for n: int in mini(a.size(), b.size()):
		if int(a[n]) != int(b[n]):
			return int(a[n]) < int(b[n])
	return a.size() < b.size()


# -- what a section holds --------------------------------------------------


## Every path in the model, ancestors included.
static func paths_in(world: BrickWorld, skip: Dictionary = {}) -> Dictionary:
	var leaves: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if not skip.has(brick.id):
			leaves[Assemblies.path_of(brick)] = 0
	var found: Dictionary = {}
	for path: String in _up_paths(leaves):
		found[path] = true
	return found


## What a section is built of, each with its step: its own parts
## ({"brick": id}) and the copies of sub-models it puts on ({"unit": path}),
## and those of every copy built in its steps ([constant IN_PARENT]). Only
## those that have a step. And what the model holds and does not show
## (BrickWorld.held): a part ({"held": its LdrModel.Placement}), and a copy
## nothing of which is here ({"unit": path}), each "unseen": numbered with
## the rest, so a step edit leaves it in its step.
static func items_of(world: BrickWorld, section: String, skip: Dictionary = {}) -> Array:
	return items_in(world, [section], skip)[section]


## [method items_of] for each of [param sections], in one reading of the
## model: section -> its items. Read a section at a time, the Wizard's
## Tower's 19 sub-models were 19 readings of its 10,101 parts, three passes
## each, twice: 1.4 s of a step edit's 2.6 (BookletLooks.items_by_step,
## race244).
static func items_in(world: BrickWorld, sections: Array, skip: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	for section: String in sections:
		out[section] = []
	for brick: BrickWorld.Brick in world.bricks():
		if brick.step < 0 or skip.has(brick.id):
			continue
		var items: Variant = out.get(home(world, Assemblies.path_of(brick)))
		if items != null:
			(items as Array).append({"brick": brick.id, "step": brick.step})
	var lowest: Dictionary = lowest_under(world, skip)
	var placed: Dictionary = paths_in(world, skip)
	for path: String in placed:
		var items: Variant = out.get(home(world, Assemblies.parent_of(path)))
		if items == null:
			continue
		var at: int = unit_step(world, path, lowest)
		if at >= 0:
			(items as Array).append({"unit": path, "step": at})
	# Up to 2026-11-11 only what is here was numbered again: a part on its
	# way, or one the catalogue lacks, kept the number it was read with, and
	# after a merge or a step taken out was written in another step, its
	# step's zoom lost (pkreview3, heldsteps).
	var held_paths: Dictionary = {}
	for item: Variant in world.held_parts():
		var placement: LdrModel.Placement = item
		var path: String = world.held_path(placement)
		held_paths[path] = 0
		if placement.step < 0:
			continue
		var items: Variant = out.get(home(world, path))
		if items != null:
			(items as Array).append({"held": placement, "step": placement.step, "unseen": true})
	for path: String in _up_paths(held_paths):
		if path.is_empty() or placed.has(path):
			continue
		var items: Variant = out.get(home(world, Assemblies.parent_of(path)))
		var at: int = int(world.unit_steps.get(path, -1))
		if items != null and at >= 0:
			(items as Array).append({"unit": path, "step": at, "unseen": true})
	return out


## The item [param item] put in step [param to], what it had kept in
## [param undo] for Builder._apply.
static func _put(world: BrickWorld, item: Dictionary, to: int, undo: Array) -> void:
	if int(item["step"]) == to and (item.has("brick") or item.has("held")
			or world.unit_steps.has(item["unit"])):
		return
	if item.has("brick"):
		var brick: BrickWorld.Brick = world.get_brick(int(item["brick"]))
		undo.append({"undo": "restep", "brick": brick.id, "step": brick.step})
		brick.step = to
	elif item.has("held"):
		var placement: LdrModel.Placement = item["held"]
		undo.append({"undo": "heldstep", "held": placement, "step": placement.step})
		placement.step = to
	else:
		var path: String = item["unit"]
		undo.append({"undo": "unitstep", "unit": path,
			"step": int(world.unit_steps.get(path, -1))})
		world.unit_steps[path] = to
	item["step"] = to


## [param undo] with each part and each copy named once, by what it had
## first: the entries of an undo group are applied in the order they were
## kept, so a part moved and then renumbered was put back to its middle
## step, not its first. With [param world], without those that would give
## a part or a copy back the step it has now: a part alone in its step made
## a step of its own is renumbered and numbered back, and an edit that
## moves nothing is none, with nothing to undo (Shell.change_steps).
static func squash(undo: Array, world: BrickWorld = null) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for entry: Dictionary in undo:
		# A part by its number, which no name of a copy or an undo can be.
		var name: Variant = int(entry["brick"]) if entry.has("brick") \
			else ("u" + str(entry["unit"]) if entry.has("unit")
				else (held_name(entry["held"]) if entry.has("held")
					else str(entry.get("undo", ""))))
		if seen.has(name):
			continue
		seen[name] = true
		if world == null or _changes(world, entry):
			out.append(entry)
	return out


## Whether [param entry], a step edit's undo, gives back what the model no
## longer has.
static func _changes(world: BrickWorld, entry: Dictionary) -> bool:
	match str(entry.get("undo", "")):
		"restep":
			var brick: BrickWorld.Brick = world.get_brick(int(entry["brick"]))
			return brick == null or brick.step != int(entry["step"])
		"heldstep":
			return (entry["held"] as LdrModel.Placement).step != int(entry["step"])
		"unitstep":
			return int(world.unit_steps.get(str(entry["unit"]), -1)) != int(entry["step"])
	return true


## Number a section's steps 0, 1, 2… in the order they were, with no gaps:
## after an edit has emptied one, or made one between two. A step the file
## has empty with a look of its own (a page of notes or pictures), between
## two that had parts before the edit ([param undo] keeps what each part's
## step was), is the author's, and is kept among them: up to metalines a part
## moved on a step took it out, and its page's look with it (pkreview3;
## BookletLooks._empty_to). One an earlier edit emptied has lost its look
## with its last part (BookletLooks.emptied), and is numbered out.
static func _tidy(world: BrickWorld, section: String, skip: Dictionary, undo: Array) -> void:
	var items: Array = items_of(world, section, skip)
	var was: Dictionary = {}        ## a part or copy -> its step before the edit
	for entry: Variant in undo:
		if not entry is Dictionary or not str((entry as Dictionary).get("undo", "")) in [
				"restep", "heldstep", "unitstep"]:
			continue
		var key: Variant = _moved_key(entry)
		if key != null and not was.has(key):
			was[key] = int(entry["step"])
	var used: Dictionary = {}
	var before: Dictionary = {}     ## the steps in use before the edit
	for item: Dictionary in items:
		used[int(item["step"])] = true
		var then: int = int(was.get(_moved_key(item), int(item["step"])))
		if then >= 0:
			before[then] = true
	if not before.is_empty():
		for step: int in int(before.keys().max()):
			if not before.has(step) and not used.has(step) \
					and not BookletLooks.of(world, section, step).is_empty():
				used[step] = true
	var order: Array = used.keys()
	order.sort()
	var place: Dictionary = {}
	for index: int in order.size():
		place[order[index]] = index
	for item: Dictionary in items:
		_put(world, item, int(place[int(item["step"])]), undo)


## What an item of [method items_of], or an undo entry of [method _put],
## moves: a part by its id, a copy by its path, a part the model holds and
## does not show by its placement; null for an entry of anything else.
static func _moved_key(entry: Dictionary) -> Variant:
	if entry.has("brick"):
		return "b%d" % int(entry["brick"])
	if entry.has("held"):
		return entry["held"]
	if entry.has("unit"):
		return "u" + str(entry["unit"])
	return null


## The steps in a section a person sees, in order: those with anything here
## in them. A step of only what the model holds and does not show (an item
## "unseen", [method items_of]) is none of them, as the timeline and the
## booklet show none: Merge, Earlier and Later, Delete and the moves pass
## over it, and it keeps its place among them.
static func steps_in(world: BrickWorld, section: String, skip: Dictionary = {}) -> Array:
	return steps_of(items_of(world, section, skip).filter(func(item: Dictionary) -> bool:
		return not item.has("unseen")))


## The steps [param items] (a section's, [method items_of]) are in, in order.
static func steps_of(items: Array) -> Array:
	var used: Dictionary = {}
	for item: Dictionary in items:
		used[int(item["step"])] = true
	var order: Array = used.keys()
	order.sort()
	return order


# -- giving a model steps ---------------------------------------------------


## Before a step edit: every part and every copy given a step. A model
## nobody gave steps takes the worked-out order (adopt_plan); in one that
## has them, a part added since goes after its section's last step, in
## the order worked out for such parts. Returns the undo for it.
static func ensure(world: BrickWorld, library: PartLibrary, skip: Dictionary = {}) -> Array:
	if not any(world, skip):
		return adopt_plan(world, library, skip)
	var undo: Array = []
	# The app's own saved steps (BrickWorld.steps_own) a person changes are
	# theirs from now on, as the worked-out ones are once adopted: kept with
	# AUTHORED_STEPS, a model they made one step is still theirs reopened.
	if world.steps_own:
		undo.append({"undo": "stepsown", "own": true})
		world.steps_own = false
	if _all_given(world, skip):
		return undo
	var numbers: Dictionary = numbers_for_file(world, library, skip, true)
	var bricks: Dictionary = numbers["bricks"]
	var changed: bool = false
	for brick_id: int in bricks:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick.step < 0:
			undo.append({"undo": "restep", "brick": brick_id, "step": -1})
			brick.step = int(bricks[brick_id])
			changed = true
	var units: Dictionary = numbers["units"]
	for path: String in units:
		if not world.unit_steps.has(path):
			undo.append({"undo": "unitstep", "unit": path, "step": -1})
			world.unit_steps[path] = int(units[path])
			changed = true
	if changed:
		var sections: Dictionary = paths_in(world, skip)
		sections[""] = true
		for section: String in sections:
			_tidy(world, section, skip, undo)
	return squash(undo)


## Whether every part and every copy of a sub-model has its step already,
## so [method ensure] has nothing to give: read in two passes, where working
## out every part's number to find none missing was 80 ms of each step edit
## on the Wizard's Tower (race244).
static func _all_given(world: BrickWorld, skip: Dictionary) -> bool:
	for brick: BrickWorld.Brick in world.bricks():
		if brick.step < 0 and not skip.has(brick.id):
			return false
	for path: String in paths_in(world, skip):
		if not world.unit_steps.has(path):
			return false
	return true


## Someone else's file with no steps, as LDraw reads it once a model put
## into it brings steps of its own: one step, every part, copy and part it
## holds and does not show in it (0), as the file reopens (Builder
## ._bring_steps). Returns the undo.
static func one_step(world: BrickWorld, skip: Dictionary = {}) -> Array:
	var undo: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if brick.step < 0 and not skip.has(brick.id):
			_put(world, {"brick": brick.id, "step": -1}, 0, undo)
	for path: String in paths_in(world, skip):
		if not world.unit_steps.has(path):
			_put(world, {"unit": path, "step": -1}, 0, undo)
	for item: Variant in world.held_parts():
		var placement: LdrModel.Placement = item
		if placement.step < 0:
			_put(world, {"held": placement, "step": -1}, 0, undo)
	return squash(undo)


## The worked-out order made the author's: every part and every copy of a
## sub-model given the numbers the plan was shown in (numbers_from_plan),
## so the first step edit on a model nobody gave steps starts from what the
## timeline showed, every step it does not change where it was. And the
## booklet's sections with them, marked on the steps they start on
## (BookletLooks.mark_sections), which the model's own steps do not say:
## the lighthouse's three banners were gone after one edit (sectionmarks).
## Returns the undo for it; nothing when the model already has steps.
static func adopt_plan(world: BrickWorld, library: PartLibrary,
		skip: Dictionary = {}) -> Array:
	var undo: Array = []
	if any(world, skip):
		return undo
	var read: Dictionary = {}
	var worked: Array[Instructions.Step] = Instructions.worked_out(world, library, skip, {}, read)
	var numbers: Dictionary = Instructions.kept_numbers(world, library, skip, worked, read)
	var bricks: Dictionary = numbers["bricks"]
	for brick_id: int in bricks:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		undo.append({"undo": "restep", "brick": brick_id, "step": brick.step})
		brick.step = int(bricks[brick_id])
	var units: Dictionary = numbers["units"]
	for path: String in units:
		undo.append({"undo": "unitstep", "unit": path,
			"step": int(world.unit_steps.get(path, -1))})
		world.unit_steps[path] = int(units[path])
	_held_as_filed(world, bricks, undo)
	if not worked.is_empty():
		undo.append_array(BookletLooks.mark_sections(world,
			Instructions.adopted_plan(world, library, skip, worked)))
	return squash(undo)


## Each part the model holds and does not show (BrickWorld.held) given the
## step of the part before it in the file, in its section, as [param
## bricks] (id -> step) numbers them, or of the first after it, where it
## is first: with the parts it came with, as a stepless file has them all
## in one step. Left unnumbered by the first step edit of a file with no
## steps, it was written in a step of its own before every other (hsfix
## Sb). Each change kept in [param undo].
static func _held_as_filed(world: BrickWorld, bricks: Dictionary, undo: Array) -> void:
	var held: Array = world.held_parts().filter(func(item: Variant) -> bool:
		return (item as LdrModel.Placement).step < 0)
	if held.is_empty():
		return
	var filed: Dictionary = {}      ## section -> [[its place in the file, its step]]
	for brick_id: int in bricks:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null or brick.origin.is_empty():
			continue
		var section: String = home(world, Assemblies.path_of(brick))
		if not filed.has(section):
			filed[section] = []
		(filed[section] as Array).append([_filed_at(brick.origin), int(bricks[brick_id])])
	for item: Variant in held:
		var placement: LdrModel.Placement = item
		var at: PackedInt32Array = _filed_at(placement.origin)
		var before: Array = []
		var after: Array = []
		for one: Array in filed.get(home(world, world.held_path(placement)), []):
			if _filed_before(one[0], at):
				if before.is_empty() or _filed_before(before[0], one[0]):
					before = one
			elif after.is_empty() or _filed_before(one[0], after[0]):
				after = one
		undo.append({"undo": "heldstep", "held": placement, "step": placement.step})
		placement.step = int(before[1]) if not before.is_empty() \
			else int(after[1]) if not after.is_empty() else 0


## Where in the file a part's [param origin] (BrickWorld.Brick.origin,
## "12/40/7") is: each line of it, outermost first.
static func _filed_at(origin: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for line: String in origin.split("/", false):
		out.append(line.to_int())
	return out


static func _filed_before(a: PackedInt32Array, b: PackedInt32Array) -> bool:
	for n: int in mini(a.size(), b.size()):
		if a[n] != b[n]:
			return a[n] < b[n]
	return a.size() < b.size()


## The worked-out order as numbers the model can keep, and a file can
## hold: {"bricks": id -> its step in its own sub-model, "units": path ->
## the step its copy goes on in, in the one that places it, or IN_PARENT}.
## The plan shows a model nobody gave steps in these (Instructions._kept),
## the first step edit gives them to it (adopt_plan), and a save writes
## them: what the person saw is what is kept.
static func numbers_from_plan(world: BrickWorld, library: PartLibrary,
		skip: Dictionary = {}) -> Dictionary:
	var read: Dictionary = {}
	var worked: Array[Instructions.Step] = Instructions.worked_out(world, library, skip, {}, read)
	return Instructions.kept_numbers(world, library, skip, worked, read)


## [param steps], a plan, as numbers the model can keep ([method
## numbers_of]), each section numbered 0, 1, 2… and every copy of a
## sub-model stepped as its first copy is. With [param in_place], every copy
## not built on the side is built in its parent's steps ([constant
## IN_PARENT]), so the numbers are [param steps]' own.
static func adopted(world: BrickWorld, steps: Array[Instructions.Step],
		skip: Dictionary = {}, in_place: bool = false) -> Dictionary:
	var numbers: Dictionary = numbers_of(world, steps, skip, in_place)
	_tidy_numbers(world, numbers, skip)
	_copies_alike(world, numbers, skip)
	return numbers


## The numbers of [param steps], a plan: each part the step it is in, and
## each copy of a sub-model the step it goes on in. One built on the side
## goes on in the step that puts it on; one built where it stands, in the
## step its first part goes in, and is built whole there, in its own steps.
## The plan may build a sub-model where it stands round another step: the
## lighthouse's keeper was put on in step 45, between the island's last two.
## The model's steps cannot hold that, and given the step of its last part
## the island was built after the keeper, every step of it one later than
## the person had read it (stepsnum).
##
## With [param in_place], every copy but those built on the side is built in
## the steps of the one that places it ([constant IN_PARENT]): the plan's
## own order, which builds the castle's towers and walls a course of each in
## turn, as no sub-model built whole can.
static func numbers_of(world: BrickWorld, steps: Array[Instructions.Step],
		skip: Dictionary = {}, in_place: bool = false) -> Dictionary:
	var bricks: Dictionary = {}
	var aside: Dictionary = {}      ## a copy built on the side -> the step that puts it on
	for index: int in steps.size():
		var step: Instructions.Step = steps[index]
		for brick_id: int in step.brick_ids:
			bricks[brick_id] = index
		if step.callout > 0 and step.callout_step == 0:
			for ids: PackedInt64Array in step.copies:
				var copy: String = _copy_made_of(world, ids)
				if not copy.is_empty():
					aside[copy] = index
	if in_place:
		var units: Dictionary = {}
		for path: String in paths_in(world, skip):
			if not path.is_empty():
				units[path] = IN_PARENT
		units.merge(aside, true)
		return {"bricks": bricks, "units": units}
	var first: Dictionary = {}
	for brick_id: int in bricks:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null or skip.has(brick_id):
			continue
		var path: String = Assemblies.path_of(brick)
		first[path] = mini(int(first.get(path, bricks[brick_id])), int(bricks[brick_id]))
	var units: Dictionary = _up_paths(first)
	units.erase("")
	units.merge(aside, true)
	return {"bricks": bricks, "units": units}


## Whether [param steps], a plan of the steps a model can keep
## (Instructions._kept), builds its copies in their parents' steps: a step
## holds a part of a section other than its own (in a callout, of the copy
## it shows). Its numbers are then [method numbers_of]'s with in_place;
## read without, the castle's paced save wrote each tower whole.
static func in_place_plan(world: BrickWorld, steps: Array[Instructions.Step]) -> bool:
	for step: Instructions.Step in steps:
		if step.authored_step < 0:
			continue
		for brick_id: int in (step.shown_ids if step.in_callout() else step.brick_ids):
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			if brick != null and Assemblies.path_of(brick) != step.authored_in:
				return true
	return false


## The copy of a sub-model [param ids] make: the path every one of them is
## under.
static func _copy_made_of(world: BrickWorld, ids: PackedInt64Array) -> String:
	var shared: PackedStringArray = PackedStringArray()
	var started: bool = false
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null:
			continue
		var segments: PackedStringArray = Assemblies.segments(Assemblies.path_of(brick))
		if not started:
			shared = segments
			started = true
			continue
		var same: int = 0
		while same < mini(shared.size(), segments.size()) and shared[same] == segments[same]:
			same += 1
		shared = shared.slice(0, same)
	return "/".join(shared)


## [param numbers] ([method numbers_of]) with each section's steps
## numbered 0, 1, 2… in the order they were, as [method _tidy] numbers a
## model's.
static func _tidy_numbers(world: BrickWorld, numbers: Dictionary, skip: Dictionary) -> void:
	var bricks: Dictionary = numbers["bricks"]
	var units: Dictionary = numbers["units"]
	var used: Dictionary = {}       ## section -> {number: true}
	var own: Dictionary = {}        ## part id -> its section
	var placed: Dictionary = {}     ## a copy put on in a step -> the section it is put on in
	for path: String in units:
		if int(units[path]) != IN_PARENT:
			placed[path] = home(world, Assemblies.parent_of(path), units)
	for brick_id: int in bricks:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null or skip.has(brick_id):
			continue
		var section: String = home(world, Assemblies.path_of(brick), units)
		own[brick_id] = section
		if not used.has(section):
			used[section] = {}
		(used[section] as Dictionary)[int(bricks[brick_id])] = true
	for path: String in placed:
		var parent: String = placed[path]
		if not used.has(parent):
			used[parent] = {}
		(used[parent] as Dictionary)[int(units[path])] = true
	var place: Dictionary = {}      ## section -> {number: its place}
	for section: String in used:
		var order: Array = (used[section] as Dictionary).keys()
		order.sort()
		var at: Dictionary = {}
		for index: int in order.size():
			at[order[index]] = index
		place[section] = at
	for brick_id: int in own:
		bricks[brick_id] = int(place[own[brick_id]][int(bricks[brick_id])])
	for path: String in placed:
		units[path] = int(place[placed[path]][int(units[path])])


## Every copy of a sub-model in [param numbers] stepped as its first copy
## is, part for part: a file writes a sub-model once, from its first copy
## (LdrModel.write_tree), so a second copy the plan built in an order of its
## own was built as the first once saved and opened again (10016-1's second
## pair of wheels). A copy whose parts are not the first's, part for part,
## keeps its own. So does one built in the model's own steps, whose parts
## the file writes there, each copy's its own (IN_PARENT).
static func _copies_alike(world: BrickWorld, numbers: Dictionary, skip: Dictionary) -> void:
	var bricks: Dictionary = numbers["bricks"]
	var units: Dictionary = numbers["units"]
	var own: Dictionary = {}       ## path -> its own bricks, by id
	for brick: BrickWorld.Brick in world.bricks():
		if skip.has(brick.id) or not bricks.has(brick.id):
			continue
		var path: String = Assemblies.path_of(brick)
		if path.is_empty():
			continue
		if not own.has(path):
			own[path] = []
		(own[path] as Array).append(brick)
	var by_definition: Dictionary = {}
	var inside: Dictionary = {}    ## path -> the copies directly in it
	var lowest: Dictionary = {}    ## path -> the lowest number of a part under it
	for brick: BrickWorld.Brick in world.bricks():
		if skip.has(brick.id):
			continue
		var under: String = ""
		for segment: String in Assemblies.segments(Assemblies.path_of(brick)):
			under = Assemblies.join(under, segment)
			lowest[under] = mini(int(lowest.get(under, brick.id)), brick.id)
	for path: String in paths_in(world, skip):
		var parent: String = Assemblies.parent_of(path)
		if not inside.has(parent):
			inside[parent] = []
		(inside[parent] as Array).append(path)
		if int(units.get(path, -1)) == IN_PARENT and home(world, path, units).is_empty():
			continue
		var named: String = Assemblies.definition(Assemblies.leaf(path))
		if not by_definition.has(named):
			by_definition[named] = []
		(by_definition[named] as Array).append(path)
	for named: String in by_definition:
		var copies: Array = by_definition[named]
		if copies.size() < 2:
			continue
		# The first as the file writes it: outermost, then by name.
		copies.sort_custom(func(a: String, b: String) -> bool:
			if a.count("/") != b.count("/"):
				return a.count("/") < b.count("/")
			return a.naturalnocasecmp_to(b) < 0)
		var first: String = copies[0]
		var model: Array = own.get(first, [])
		model.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
		for copy: String in copies.slice(1):
			var copied: Array = own.get(copy, [])
			copied.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
			if copied.size() != model.size():
				continue
			var alike: bool = true
			for n: int in copied.size():
				if (copied[n] as BrickWorld.Brick).part_id != (model[n] as BrickWorld.Brick).part_id:
					alike = false
					break
			if not alike:
				continue
			for n: int in copied.size():
				bricks[(copied[n] as BrickWorld.Brick).id] = bricks[(model[n] as BrickWorld.Brick).id]
			# The copies inside it as the first's, each the one read in its
			# place, as its parts are: the copies of a sub-model are numbered
			# across the model, so the second car's wheels are Wheel#3 and
			# Wheel#4, and looked for as the first's Wheel#1, none was found;
			# the second car's wheels went on in a step the first's did not,
			# and a save wrote the car once (cffix).
			var theirs: Array = _in_order(inside.get(first, []), lowest)
			var ours: Array = _in_order(inside.get(copy, []), lowest)
			if theirs.size() != ours.size():
				continue
			for n: int in theirs.size():
				var path: String = theirs[n]
				var twin: String = ours[n]
				if Assemblies.definition(Assemblies.leaf(path)) \
						== Assemblies.definition(Assemblies.leaf(twin)) \
						and units.has(path) and units.has(twin):
					units[twin] = units[path]


## [param paths] in the order their parts were read: by the lowest number
## of a part under each ([param lowest]).
static func _in_order(paths: Array, lowest: Dictionary) -> Array:
	var out: Array = paths.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool:
		return int(lowest.get(a, 0)) < int(lowest.get(b, 0)))
	return out


## The numbers to write into a file for a model that has the author's
## steps, the same shape as [method numbers_from_plan]. A part added since
## the steps were made, with none of its own, goes after its section's last
## step — in the order worked out for those parts when [param worked] is
## set, which a save can afford and the autosave, a second after every
## change, cannot.
static func numbers_for_file(world: BrickWorld, library: PartLibrary,
		skip: Dictionary = {}, worked: bool = false) -> Dictionary:
	var lowest: Dictionary = lowest_under(world, skip)
	var last: Dictionary = {}       ## section -> its last step
	var bricks: Dictionary = {}
	var units: Dictionary = {}
	var loose: Array[int] = []
	for brick: BrickWorld.Brick in world.bricks():
		if skip.has(brick.id):
			continue
		var section: String = home(world, Assemblies.path_of(brick))
		if brick.step >= 0:
			bricks[brick.id] = brick.step
			last[section] = maxi(int(last.get(section, 0)), brick.step)
		else:
			loose.append(brick.id)
	for path: String in paths_in(world, skip):
		var at: int = unit_step(world, path, lowest)
		if at == IN_PARENT:
			units[path] = at
		elif at >= 0:
			units[path] = at
			var parent: String = home(world, Assemblies.parent_of(path))
			last[parent] = maxi(int(last.get(parent, 0)), at)
	# And each copy nothing of which is here, made of what the model holds
	# and does not show (BrickWorld.held), in its own step, as items_in
	# numbers it. Left out, it was written in its section's first step, and
	# the step it was in was left empty with its looks (hscheck E5_own).
	var held_paths: Dictionary = {}
	for item: Variant in world.held_parts():
		held_paths[world.held_path(item as LdrModel.Placement)] = 0
	for path: String in _up_paths(held_paths):
		var at: int = int(world.unit_steps.get(path, -1))
		if path.is_empty() or units.has(path) or at < 0 and at != IN_PARENT:
			continue
		units[path] = at
		if at >= 0:
			var parent: String = home(world, Assemblies.parent_of(path))
			last[parent] = maxi(int(last.get(parent, 0)), at)
	if loose.is_empty():
		return {"bricks": bricks, "units": units}
	# After the steps of what the model holds and does not show too, which
	# the file writes in theirs: a part put down since, numbered after the
	# last step here, went into one of those.
	for item: Variant in world.held_parts():
		var placement: LdrModel.Placement = item
		if placement.step >= 0:
			var section: String = home(world, world.held_path(placement))
			last[section] = maxi(int(last.get(section, 0)), placement.step)
	# After the author's: in a step of their own, or the worked-out ones.
	var order: Dictionary = {}
	if worked and library != null:
		for step: Instructions.Step in Instructions.plan(world, library, skip, {}, true):
			if step.authored_step >= 0:
				continue
			for brick_id: int in step.brick_ids:
				order[brick_id] = step.number
	for brick_id: int in loose:
		var section: String = home(world, Assemblies.path_of(world.get_brick(brick_id)))
		bricks[brick_id] = int(last.get(section, -1)) + 1 + int(order.get(brick_id, 0))
	for path: String in paths_in(world, skip):
		if not units.has(path):
			units[path] = int(last.get(home(world, Assemblies.parent_of(path)), -1)) + 1
	return {"bricks": bricks, "units": units}


## The steps of the copy at [param path], built in steps of its own, made
## steps of the section that puts it on, as taking it apart leaves its parts
## there (Assemblies.ungroup): where the copy was put on, after the copies
## that step built before it, each of its steps in turn, then the rest of
## that step, and every step after it as many later, numbered with no gaps.
## The build goes in the order it did. Left as they were, its parts were
## numbered in steps of a sub-model that was gone, and went in among the
## first steps of the one they were now in; put first in the step, 7140-1's
## Biggs, taken apart, was built before the ship and the support vehicle the
## step puts on beside him, which the booklet had built first (stepsiblings).
## {"bricks": id -> step, "units": path -> step} of what it holds, "held"
## [[a part the model does not show, its step]] of the section round it
## (BrickWorld.held), and "steps"
## {"section": the one it is put on in, "at": the step that put it on,
## "outer": each of that one's steps -> the step it is now (the one that put
## it on, the step after its last), "inner": each of the copy's -> the step
## it is now, and "before": the step the copies built before it are now in,
## when there are any}; empty for a copy built in its parent's steps
## already, or a model with no steps.
static func inlined(world: BrickWorld, path: String, skip: Dictionary = {}) -> Dictionary:
	if path.is_empty() or in_parent(world, path) or not any(world, skip):
		return {}
	var outer: String = home(world, Assemblies.parent_of(path))
	var read: Dictionary = items_in(world, [path, outer], skip)
	# What the copy holds and does not show goes with the rest of its parts
	# (Builder._carry: BrickWorld.held_paths), so it is numbered with them,
	# and its step's look with it. Not in a copy of someone else's file
	# (BrickWorld.unit_chains), whose save keeps that part's line in the
	# copy's section and with it the copy (SourceFile.patch); the steps it is
	# in go with the rest of the section round it. Up to 2026-11-11 it was
	# kept out in the app's own file too: written in a copy of its own, which
	# an open read as a part the catalogue lacks, and then, its path carried,
	# in the step of the copy's first part, its step's look lost (hscheck
	# R_own_ungroup).
	if world.unit_chains.has(path):
		read[path] = (read[path] as Array).filter(func(item: Dictionary) -> bool:
			return not item.has("unseen"))
	var at: int = -1
	for item: Dictionary in read[outer]:
		if str(item.get("unit", "")) == path:
			at = int(item["step"])
	var own: Array = steps_of(read[path])
	if at < 0 or own.is_empty():
		return {}
	# Where the step built it among the sub-models it puts on, as the
	# booklet builds them (Instructions._authored_from): those it builds
	# first, the sections the step puts on and the callouts ahead of it, stay
	# in the step; it, and the rest of the step, after them.
	var others: Dictionary = {}     ## a copy the step puts on -> true
	for item: Dictionary in read[outer]:
		if item.has("unit") and int(item["step"]) == at and str(item["unit"]) != path:
			others[str(item["unit"])] = true
	var first_at: Dictionary = {}   ## a copy -> the plan's first step with a part of it
	if not others.is_empty() and world.library != null:
		var watched: Array = others.keys()
		watched.append(path)
		var steps: Array[Instructions.Step] = Instructions.plan(world, world.library, skip,
			{}, true)
		for index: int in steps.size():
			for brick_id: int in steps[index].brick_ids:
				var brick: BrickWorld.Brick = world.get_brick(brick_id)
				var brick_path: String = Assemblies.path_of(brick) if brick != null else ""
				for unit: String in watched:
					if not first_at.has(unit) and Assemblies.within(brick_path, unit):
						first_at[unit] = index
	var mine: int = int(first_at.get(path, -1))
	var built_before := func(item: Dictionary) -> bool:
		return item.has("unit") and others.has(str(item["unit"])) and mine >= 0 \
			and int(first_at.get(str(item["unit"]), mine)) < mine
	var outer_at := func(item: Dictionary) -> int:
		var step: int = int(item["step"])
		if step < at or built_before.call(item):
			return step
		return step + own.size() + 1
	var inner: Dictionary = {}      ## its step -> where it goes
	for index: int in own.size():
		inner[own[index]] = at + 1 + index
	var numbered: Array = []        ## [item, its step before the gaps are closed]
	var before: bool = false
	for item: Dictionary in read[outer]:
		if str(item.get("unit", "")) != path:
			numbered.append([item, outer_at.call(item)])
			before = before or built_before.call(item)
	for item: Dictionary in read[path]:
		numbered.append([item, int(inner[int(item["step"])])])
	var used: Dictionary = {}
	for one: Array in numbered:
		used[int(one[1])] = true
	var order: Array = used.keys()
	order.sort()
	var place: Dictionary = {}
	for index: int in order.size():
		place[order[index]] = index
	var bricks: Dictionary = {}
	var units: Dictionary = {}
	var held: Array = []
	for one: Array in numbered:
		var item: Dictionary = one[0]
		var to: int = int(place[int(one[1])])
		# Every part, its step changed or not: the change takes these as the
		# steps it gives, and numbers no other (rehomed).
		if item.has("brick"):
			bricks[int(item["brick"])] = to
		elif item.has("held"):
			held.append([item["held"], to])
		else:
			units[str(item["unit"])] = to
	var outer_steps: Dictionary = {}
	for item: Dictionary in read[outer]:
		var step: int = int(item["step"])
		if str(item.get("unit", "")) != path and not built_before.call(item):
			outer_steps[step] = int(place[step if step < at else step + own.size() + 1])
	var inner_steps: Dictionary = {}
	for step: int in own:
		inner_steps[step] = int(place[int(inner[step])])
	var steps: Dictionary = {"section": outer, "at": at, "outer": outer_steps,
		"inner": inner_steps}
	if before:
		steps["before"] = int(place[at])
	return {"bricks": bricks, "units": units, "held": held, "steps": steps}


## What a change to the tree (Builder.regroup) put in a section other than
## the one it was stepped in, numbered in the one it is in now: a part, and a
## copy built in steps of its own, put on in a step. Taken out to a section
## round the one it was in, it goes in the step that section put that one on
## in; put into another, after that one's last step, in the order it was
## built. Then each section it left or went to is numbered 0, 1, 2… again.
## Left with their numbers, they were numbered in the steps of a section they
## were no longer in: Ungroup on two parts of 7140-1's upper left wing, put on
## in a step of the ship's, left them in the ship's step of the wing's number
## for them, and the wing dragged out of the ship went on in a step of the
## model's that the model has none of (stepsiblings).
## [param was] is brick id -> its path before the change, [param units] the
## copies' steps before it, [param carry] where it put each assembly (as
## regroup's: unset, none), [param given] the steps it gave itself (regroup's
## numbers), left as given. Returns the undo, each part and copy once, as
## the edits here do: nothing when nothing changed section.
static func rehomed(world: BrickWorld, was: Dictionary, units: Dictionary, carry: Callable,
		given: Dictionary, skip: Dictionary = {}) -> Array:
	var undo: Array = []
	if not any(world, skip):
		return undo
	var to_of := func(path: String) -> Array:
		return carry.call(path) if carry.is_valid() else [path]
	var numbered: Dictionary = {}
	for path: String in given.get("units", {}):
		for to: String in to_of.call(path):
			numbered[to] = true
	var stepped: Dictionary = given.get("bricks", {})
	# [item, the section it is in now, the one it was in, the path its own
	# copies are read up from], for each part and copy whose section changed.
	var moving: Array = []
	for brick_id: int in was:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null or brick.step < 0 or skip.has(brick_id) or stepped.has(brick_id):
			continue
		var from: String = home(world, str(was[brick_id]), units)
		var now: String = home(world, Assemblies.path_of(brick))
		if from != now and not (to_of.call(from) as Array).has(now):
			moving.append([{"brick": brick_id, "step": brick.step}, now, from, str(was[brick_id])])
	for path: String in units:
		var step: int = int(units[path])
		if step < 0:
			continue
		for to: String in to_of.call(path):
			if numbered.has(to) or int(world.unit_steps.get(to, -1)) != step:
				continue
			var from: String = home(world, Assemblies.parent_of(path), units)
			var now: String = home(world, Assemblies.parent_of(to))
			if from != now and not (to_of.call(from) as Array).has(now):
				moving.append([{"unit": to, "step": step}, now, from, Assemblies.parent_of(path)])
	if moving.is_empty():
		return undo
	var going: Dictionary = {}      ## an item's name -> true
	for one: Array in moving:
		going[name_of(one[0])] = true
	var into: Dictionary = {}       ## a section -> [[the order it was built in, item]]
	var touched: Dictionary = {}
	for one: Array in moving:
		var item: Dictionary = one[0]
		var now: String = one[1]
		touched[now] = true
		for left: String in to_of.call(str(one[2])):
			touched[left] = true
		# Out to a section round it: the step that put on the copy it was in.
		var at: int = -1
		var path: String = one[3]
		while not path.is_empty():
			if home(world, Assemblies.parent_of(path), units) == now:
				at = int(units.get(path, -1))
				break
			path = Assemblies.parent_of(path)
		if at >= 0:
			_put(world, item, at, undo)
			continue
		if not into.has(now):
			into[now] = []
		(into[now] as Array).append([key_of(world, str(one[2]), int(item["step"]), {}, {}, units),
			item])
	for now: String in into:
		var last: int = -1
		for item: Dictionary in items_of(world, now, skip):
			if not going.has(name_of(item)):
				last = maxi(last, int(item["step"]))
		var order: Array = into[now]
		order.sort_custom(func(a: Array, b: Array) -> bool: return before(a[0], b[0]))
		var step: int = last
		var key: Array = []
		for one: Array in order:
			if one[0] != key:
				step += 1
				key = one[0]
			_put(world, one[1], step, undo)
	for section: String in touched:
		_tidy(world, section, skip, undo)
	return squash(undo)


## The name of an item of [method items_of], as every reader of them names
## it: a part by its id, a copy by "u" and its path, and a part the model
## holds and does not show by its placement ([method held_name]). Up to
## 2026-11-11 such a part was read as a part by its id, and a drag in the
## tree into a copy holding one stopped on a script error (hscheck R).
static func name_of(item: Dictionary) -> String:
	if item.has("held"):
		return held_name(item["held"])
	return ("u" + str(item["unit"])) if item.has("unit") else str(item["brick"])


## A part the model holds and does not show (BrickWorld.held), by its
## placement, as an item ([method name_of]), an undo ([method squash]) and a
## step's look (BookletLooks.item_name) name it.
static func held_name(placement: Object) -> String:
	return "h%d" % placement.get_instance_id()


# -- the app's own saved steps, after an edit ---------------------------------


## After an edit of a model whose steps are the app's own, read back from its
## file (BrickWorld.steps_own): each part it put down ([param added], ids)
## given the step of what it rests on, the latest where it rests on several,
## or a new last step of its section where it rests on nothing of it (on the
## floor, or held by what stands beside it), or past a full step of parts
## put down since the open ([method _step_on]); and each part it moved
## ([param moved], by any means) left in its step while what holds it is
## built by then ([method _needs]), else put in the step of the latest of
## what holds it. The parts are followed from the bottom up, by what holds
## what ([method _bottom_up]). A part put in a later step carries up with it
## each part it holds that the edit left in an earlier step and nothing else
## holds by then ([method _carry_up]); no other part's step changes, and a
## step the edit emptied is gone with its last part, as the writer writes
## only steps with something in them. What holds a part is what its boxes,
## one cell lower, meet in the builder's [param lattice], but what sits
## inside it ([method _holding]): read about the parts themselves. A part put on one put down in the same
## edit takes that one's step, the lowest read first. A copy of a sub-model
## put down whole (pasted) is built as the sub-model's other copies are, its
## parts in their steps ([method _steps_as_twin], the one time the whole
## model is read), and put on in the step of what it rests on, or a new last
## step, as a part is: left with none, it was planned after the last, and
## opened again from its save, in the step its line was written in (the
## nested model's pasted copy, 8 of 10 parts in another step). Worked out afresh at each
## open, these steps were the plan of a model given its parts in another
## order: a part put on the castle's top moved 240 of its 400 steps
## (stepkeep2). Returns the undo for it. [param any_steps] follows a model's
## steps whoever's they are: a design submitted again, whose parts are the
## design's and not ones a person adds after the last (Assistant._steps_carried),
## and whose moved parts keep their step only while everything that holds
## them is built by then.
static func follow_saved(world: BrickWorld, lattice: BrickLattice, added: Array,
		moved: Array, skip: Dictionary = {}, any_steps: bool = false) -> Array:
	var undo: Array = []
	if not (world.steps_own or any_steps) or lattice == null or not any(world, skip):
		return undo
	var placed: Array = []
	var copies: Dictionary = {}     ## a copy put down whole -> its parts
	for id: Variant in added:
		var brick: BrickWorld.Brick = world.get_brick(int(id))
		if brick == null or skip.has(brick.id) or lattice.boxes_of(brick.id).is_empty():
			continue
		placed.append(brick)
		var copy: String = _unstepped_copy(world, Assemblies.path_of(brick))
		if not copy.is_empty():
			(copies.get_or_add(copy, []) as Array).append(brick)
	var lowest: Callable = func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool:
		var low_a: int = BrickLattice._bound_of(lattice.boxes_of(a.id))[1]
		var low_b: int = BrickLattice._bound_of(lattice.boxes_of(b.id))[1]
		return low_a < low_b if low_a != low_b else a.id < b.id
	var given: Dictionary = {}      ## a part put down in this edit -> the step it was given
	var last: Dictionary = {}       ## section -> the new last step given in this edit
	var full: Dictionary = {}       ## section -> {step: its parts, "most": the plan's per step}
	var order: Array = copies.keys()
	for copy: String in order:
		(copies[copy] as Array).sort_custom(lowest)
	order.sort_custom(func(a: String, b: String) -> bool:
		return lowest.call((copies[a] as Array)[0], (copies[b] as Array)[0]))
	for copy: String in order:
		_steps_as_twin(world, copy, skip, undo)
		var section: String = home(world, Assemblies.parent_of(copy))
		var at: int = -1
		for brick: BrickWorld.Brick in copies[copy]:
			for rest: Array in _rests_in(world, lattice, brick, section, skip, given):
				at = maxi(at, int(rest[0]))
		if at < 0:
			at = _new_last(world, section, skip, last)
		undo.append({"undo": "unitstep", "unit": copy, "step": -1})
		world.unit_steps[copy] = at
	# Each part put down with no step yet, and each moved: typed, nudged,
	# turned, or picked up and put down, as the mouse drags a part
	# (Builder._put_carried marks those). Up to sk2fix a dragged part kept the
	# step it was lifted from wherever it went, and the station's brick of
	# step 2 put on a step-40 top was shown in the air (sk2review F1).
	var parts: Array = placed.filter(func(brick: BrickWorld.Brick) -> bool: return brick.step < 0)
	var seen: Dictionary = {}
	for brick: BrickWorld.Brick in parts:
		seen[brick.id] = true
	for id: Variant in moved:
		var brick: BrickWorld.Brick = world.get_brick(int(id))
		if brick == null or seen.has(brick.id) or given.has(brick.id) or skip.has(brick.id) \
				or lattice.boxes_of(brick.id).is_empty():
			continue
		seen[brick.id] = true
		parts.append(brick)
	var later: Array = []           ## parts put in a later step than they had
	for brick: BrickWorld.Brick in _bottom_up(lattice, parts, lowest, skip):
		var section: String = home(world, Assemblies.path_of(brick))
		var under: Array = _rests_in(world, lattice, brick, section, skip, given)
		var was: int = brick.step
		if was >= 0 and (under.is_empty() or _needs(under, any_steps) <= was):
			continue
		var at: int = _step_on(world, under, section, skip, last, full)
		undo.append({"undo": "restep", "brick": brick.id, "step": brick.step})
		brick.step = at
		given[brick.id] = at
		if full.has(section):
			var counts: Dictionary = full[section]
			counts[at] = int(counts.get(at, 0)) + 1
		if was >= 0 and at > was:
			later.append(brick)
	_carry_up(world, lattice, later, skip, given, any_steps, undo)
	return undo


## The step by which what holds a moved part ([param under], [method
## _rests_in]'s, not empty) is built: the first of it, as a person's own
## booklet and the share's steps test hold a part (Tested.Steps: a part
## stands once anything it rests on stands), or, for a design submitted
## again ([param every]), the latest (dfrev F3: a brick moved across a
## step-1 wall and a step-9 one stays out of step 1). A person's step is
## theirs: by the latest, a one-stud nudge of a brick bridging two walls
## built apart took it, and everything standing on it, to the later wall's
## step.
static func _needs(under: Array, every: bool) -> int:
	var at: int = int((under[0] as Array)[0])
	for rest: Array in under:
		at = maxi(at, int(rest[0])) if every else mini(at, int(rest[0]))
	return at


## Each part of [param later], put in a later step by this edit, carries up
## with it each part it holds ([method _holding]) that is left in an earlier
## step of its section and is held by then by nothing else ([method _needs]):
## into the step it is held from, then on up through what that one holds. A
## window put in a later step left the plate capping it in the step before,
## built in the air (dfrev2 G1). Only ever into a later step one of the parts
## already has, so it ends; nothing goes earlier, and a part put earlier
## carries nothing (what it holds is built after it as before).
static func _carry_up(world: BrickWorld, lattice: BrickLattice, later: Array, skip: Dictionary,
		given: Dictionary, every: bool, undo: Array) -> void:
	var index: int = 0
	while index < later.size():
		var holder: BrickWorld.Brick = later[index]
		index += 1
		var section: String = home(world, Assemblies.path_of(holder))
		for upper_id: int in _holding(lattice, holder.id, skip, 1):
			var upper: BrickWorld.Brick = world.get_brick(upper_id)
			if upper == null or upper.step < 0 or upper.step >= holder.step \
					or home(world, Assemblies.path_of(upper)) != section:
				continue
			var under: Array = _rests_in(world, lattice, upper, section, skip, given)
			if under.is_empty() or _needs(under, every) <= upper.step:
				continue
			undo.append({"undo": "restep", "brick": upper.id, "step": upper.step})
			upper.step = _needs(under, every)
			given[upper.id] = upper.step
			later.append(upper)


## [param parts] in the order to follow them: each after every one of them
## that holds it ([method _holding], as [method _rests_in] reads it), the
## lowest first of those free to go ([param lowest]). Two
## stacked parts moved together were followed in the order they were
## selected, and the upper, first, read the lower's old step and was built
## before it (sk2review F3). By what holds what, not by height: a part's
## lowest cell is no measure of what rests on it, as a slope or a part
## hooked under another's lip has cells above its neighbour's lowest. A ring
## of them resting on each other is broken at its lowest.
static func _bottom_up(lattice: BrickLattice, parts: Array, lowest: Callable,
		skip: Dictionary) -> Array:
	if parts.size() < 2:
		return parts
	var mine: Dictionary = {}
	for brick: BrickWorld.Brick in parts:
		mine[brick.id] = true
	var waits: Dictionary = {}      ## a part -> how many of the parts it rests on are still to go
	var holds: Dictionary = {}      ## a part -> the parts that rest on it
	for brick: BrickWorld.Brick in parts:
		var count: int = 0
		for other_id: int in _holding(lattice, brick.id, skip, -1):
			if mine.has(other_id):
				count += 1
				(holds.get_or_add(other_id, []) as Array).append(brick.id)
		waits[brick.id] = count
	var left: Array = parts.duplicate()
	left.sort_custom(lowest)
	var out: Array = []
	while not left.is_empty():
		var pick: int = 0
		for index: int in left.size():
			if int(waits[(left[index] as BrickWorld.Brick).id]) <= 0:
				pick = index
				break
		var brick: BrickWorld.Brick = left[pick]
		left.remove_at(pick)
		out.append(brick)
		for upper: int in holds.get(brick.id, []):
			waits[upper] = int(waits[upper]) - 1
	return out


## The step a part resting on [param under] ([method _rests_in]) goes in,
## in [param section]: the latest of what it rests on, or the step after
## the section's last where it rests on nothing of it ([method _new_last]).
## Where the latest holds a part put down since the model was opened (one
## from no line of its file, BrickWorld.Brick.origin) and as many parts as
## the plan puts in one step of a model this size (Instructions._per_step),
## the part starts a new step after the section's last: a builder's step is
## what they hold in their hand before looking back at the page. Up to
## sk2fix ten bricks stacked one at a time were one step, and a model built
## over several sessions piled each into the steps of its first save
## (sk2review F4). Only on a part put down since: a part put on what the
## file built goes with it, however many are there, as a detail goes with
## the wall it is on; and every other part keeps its step. [param full]
## keeps each section's counts once read.
static func _step_on(world: BrickWorld, under: Array, section: String, skip: Dictionary,
		last: Dictionary, full: Dictionary) -> int:
	var at: int = -1
	var on_new: bool = false
	for rest: Array in under:
		if int(rest[0]) > at:
			at = int(rest[0])
			on_new = false
		if int(rest[0]) == at and (rest[1] as BrickWorld.Brick).origin.is_empty():
			on_new = true
	if at < 0:
		return _new_last(world, section, skip, last)
	if not on_new:
		return at
	if not full.has(section):
		full[section] = step_counts(world, section, skip)
	var counted: Dictionary = full[section]
	if int(counted.get(at, 0)) < int(counted["most"]):
		return at
	var after: int = at
	for step: Variant in counted:
		if step is int:
			after = maxi(after, int(step))
	return after + 1


## How many of [param section]'s items ([method items_of]) each of its steps
## has (step -> count), and "most", the plan's for a section of that many
## (Instructions._per_step): what [method _step_on] reads, the same numbers
## items_of gives, in one pass over the parts with each path's section looked
## up once. Read through items_of, a part put on one put down since the open
## read Orthanc's 10,119 parts three times and made an item of each, 40 to
## 70 ms a follow where a frame is 16 (sk2fix's fixtime, failing since).
static func step_counts(world: BrickWorld, section: String, skip: Dictionary = {}) -> Dictionary:
	var by_step := PackedInt32Array()   ## step -> how many of the section's parts
	var total: int = 0
	var leaves: Dictionary = {}     ## each part's path, as paths_in reads them
	var least: Dictionary = {}      ## each stepped part's path -> its least step (lowest_under)
	var mine: Dictionary = {}       ## a path -> whether its section is [param section]
	# The parts come a copy at a time (BrickWorld keeps them in the file's
	# order), so a path's maps are read and written once a run of its parts,
	# not once a part: once a part, it was still 18 to 35 ms on Orthanc.
	var run: String = ""            ## the path of the run of parts being read
	var here: bool = false
	var low: int = -1               ## the least step of the run's parts so far
	var started: bool = false
	var skipping: bool = not skip.is_empty()
	for brick: BrickWorld.Brick in world.bricks():
		if skipping and skip.has(brick.id):
			continue
		var at: String = brick.unit if not brick.unit.is_empty() \
			else ("" if brick.group.is_empty() else brick.group + "#1")    # Assemblies.path_of
		if not started or at != run:
			if low >= 0:
				least[run] = mini(int(least.get(run, low)), low)
			started = true
			run = at
			low = -1
			leaves[run] = 0
			var known: Variant = mine.get(run)
			if known == null:
				known = home(world, run) == section
				mine[run] = known
			here = known
		var step: int = brick.step
		if step < 0:
			continue
		if low < 0 or step < low:
			low = step
		if here:
			if step >= by_step.size():
				by_step.resize(step + 64)
			by_step[step] += 1
			total += 1
	if low >= 0:
		least[run] = mini(int(least.get(run, low)), low)
	var counts: Dictionary = {}
	for step: int in by_step.size():
		if by_step[step] > 0:
			counts[step] = by_step[step]
	var lowest: Dictionary = _up_paths(least)
	var placed: Dictionary = _up_paths(leaves)
	for path: String in placed:
		if home(world, Assemblies.parent_of(path)) != section:
			continue
		var at: int = unit_step(world, path, lowest)
		if at >= 0:
			counts[at] = int(counts.get(at, 0)) + 1
			total += 1
	# What the model holds and does not show, as items_in numbers it.
	var held_paths: Dictionary = {}
	for item: Variant in world.held_parts():
		var placement: LdrModel.Placement = item
		var path: String = world.held_path(placement)
		held_paths[path] = 0
		if placement.step >= 0 and home(world, path) == section:
			counts[placement.step] = int(counts.get(placement.step, 0)) + 1
			total += 1
	for path: String in _up_paths(held_paths):
		if path.is_empty() or placed.has(path) \
				or home(world, Assemblies.parent_of(path)) != section:
			continue
		var at: int = int(world.unit_steps.get(path, -1))
		if at >= 0:
			counts[at] = int(counts.get(at, 0)) + 1
			total += 1
	counts["most"] = Instructions._per_step(total)
	return counts


## The step after [param section]'s last, the same for every part an edit
## puts there ([param last] keeps it).
static func _new_last(world: BrickWorld, section: String, skip: Dictionary,
		last: Dictionary) -> int:
	if not last.has(section):
		var latest: int = -1
		for step: Variant in step_counts(world, section, skip):
			if step is int:
				latest = maxi(latest, int(step))
		last[section] = latest + 1
	return int(last[section])


## The outermost copy round [param path] that has no step in the section
## that places it: one put down since the model was read. "" for none.
static func _unstepped_copy(world: BrickWorld, path: String) -> String:
	var at: String = ""
	for segment: String in Assemblies.segments(path):
		at = Assemblies.join(at, segment)
		if not world.unit_steps.has(at):
			return at
	return ""


## The copy [param copy] given the steps another copy of its sub-model has:
## each of its own parts and each of its own copies', the same parts in the
## same order, the step of the same part there, and each copy inside it the
## step the same copy has there. A sub-model has one set of steps, which the
## file writes once. Nothing where no other copy is built of the same.
static func _steps_as_twin(world: BrickWorld, copy: String, skip: Dictionary, undo: Array) -> void:
	var definition: String = Assemblies.definition(Assemblies.leaf(copy))
	var own: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if not skip.has(brick.id):
			(own.get_or_add(Assemblies.path_of(brick), []) as Array).append(brick)
	for path: String in own:
		(own[path] as Array).sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool:
			return a.id < b.id)
	var mine: Array = own.keys().filter(func(path: String) -> bool:
		return path == copy or path.begins_with(copy + "/"))
	for twin: String in world.unit_steps:
		if twin == copy or Assemblies.definition(Assemblies.leaf(twin)) != definition \
				or twin.begins_with(copy + "/"):
			continue
		var same: bool = true
		for path: String in mine:
			var theirs: Array = own.get(twin + path.substr(copy.length()), [])
			var ours: Array = own[path]
			same = same and theirs.size() == ours.size()
			for n: int in ours.size() if same else 0:
				same = same and (ours[n] as BrickWorld.Brick).part_id \
					== (theirs[n] as BrickWorld.Brick).part_id
		if not same:
			continue
		for path: String in mine:
			var theirs: Array = own[twin + path.substr(copy.length())]
			var ours: Array = own[path]
			for n: int in ours.size():
				var brick: BrickWorld.Brick = ours[n]
				var step: int = (theirs[n] as BrickWorld.Brick).step
				if brick.step != step:
					undo.append({"undo": "restep", "brick": brick.id, "step": brick.step})
					brick.step = step
			if path != copy and not world.unit_steps.has(path):
				var there: String = twin + path.substr(copy.length())
				if world.unit_steps.has(there):
					undo.append({"undo": "unitstep", "unit": path, "step": -1})
					world.unit_steps[path] = int(world.unit_steps[there])
		return


## Every step the model has taken off it: each part's, each copy's, each
## part it holds and does not show, the looks of single steps (the whole
## booklet's stay), and its steps no longer the app's own saved ones, so they
## are worked out afresh from the model as it is, as a model nobody gave steps
## has them (Shell's Plan steps, edit_steps "plan"). Returns the undo for it.
static func cleared(world: BrickWorld, skip: Dictionary = {}) -> Array:
	var undo: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if brick.step >= 0 and not skip.has(brick.id):
			undo.append({"undo": "restep", "brick": brick.id, "step": brick.step})
			brick.step = -1
	for path: String in world.unit_steps.keys():
		var was: int = int(world.unit_steps[path])
		undo.append({"undo": "unitstep", "unit": path, "step": was, "kept": was == -1})
	world.unit_steps.clear()
	for item: Variant in world.held_parts():
		var placement: LdrModel.Placement = item
		if placement.step >= 0:
			undo.append({"undo": "heldstep", "held": placement, "step": placement.step})
			placement.step = -1
	var wide: Dictionary = BookletLooks.booklet_wide(world.step_looks)
	if wide != world.step_looks:
		undo.append({"undo": "steplooks", "looks": world.step_looks.duplicate(true)})
		world.step_looks = wide
	if world.steps_own:
		undo.append({"undo": "stepsown", "own": true})
		world.steps_own = false
	return undo


## The steps of [param section] that put on what holds [param brick]
## ([method _holding]): a
## part of the section by its own step ([param given]'s, for one put down
## in the same edit), a part of a copy built on the side inside it by the
## step the section puts that copy on. What is outside the section (the
## model round a copy built on the side, which is built apart from it), and
## what has no step yet, says nothing. Each as [its step, the part it is].
static func _rests_in(world: BrickWorld, lattice: BrickLattice, brick: BrickWorld.Brick,
		section: String, skip: Dictionary, given: Dictionary) -> Array:
	var out: Array = []
	for other_id: int in _holding(lattice, brick.id, skip, -1):
		var other: BrickWorld.Brick = world.get_brick(other_id)
		if other == null:
			continue
		var path: String = Assemblies.path_of(other)
		var step: int = -1
		if home(world, path) == section:
			step = int(given.get(other.id, other.step))
		elif section.is_empty() or path.begins_with(section + "/"):
			# The copy directly in the section's steps that holds it: the
			# outermost one under the section built in steps of its own.
			var at: String = section
			for segment: String in Assemblies.segments(path).slice(
					Assemblies.segments(section).size()):
				at = Assemblies.join(at, segment)
				if not in_parent(world, at):
					step = int(world.unit_steps.get(at, -1))
					break
		if step >= 0:
			out.append([step, other])
	return out


## The parts that hold [param brick_id] ([param way] -1) or that it holds
## (+1): what its boxes meet one cell lower, or one higher, as a part lifted
## one cell is what its studs reach (BrickLattice.moved_by). Of a part it
## meets where it stands, inside it or it inside that (a pane in its window,
## a pin in its hole, a figure in its seat, a drawer in its cupboard), only
## the one reaching lower holds: the window its pane, never the pane its
## window. Read as what the boxes meet, a window was held by its own pane,
## put in after it, and a framed window dragged a stud went to the pane's
## step with the plate on it, emptying two steps (dfrev2 G1). Two that reach
## as low (gears side by side) hold neither.
static func _holding(lattice: BrickLattice, brick_id: int, skip: Dictionary,
		way: int) -> PackedInt64Array:
	var boxes: PackedInt32Array = lattice.boxes_of(brick_id)
	var met: PackedInt64Array = lattice.blockers_boxes(BrickLattice.moved_by(boxes,
		Vector3i(0, way, 0)), brick_id, skip)
	if met.is_empty():
		return met
	var inside: PackedInt64Array = lattice.blockers_boxes(boxes, brick_id, skip)
	if inside.is_empty():
		return met
	var low: int = BrickLattice._bound_of(boxes)[1]
	var out := PackedInt64Array()
	for other: int in met:
		if not inside.has(other):
			out.append(other)
			continue
		# A part in hand has no boxes of its own to compare; met as before.
		var theirs: PackedInt32Array = lattice.boxes_of(other)
		if theirs.is_empty() or way * (BrickLattice._bound_of(theirs)[1] - low) > 0:
			out.append(other)
	return out


# -- the edits ---------------------------------------------------------------


## What a selection is, as items of the sections it is in: a part directly
## in the sub-assembly being edited ([param level]) is itself; one inside
## an assembly within it is that assembly's copy when the selection holds
## all of the copy, as a click on it selects it whole (the outermost copy
## held whole), and else itself, in its own sub-model's steps. A session
## names parts by number, and the island's rocks, named with two parts of
## the tower, stood for the island and the tower whole: "to" step 1 put
## both on in step 1, built before the baseplates there, which went to
## step 53 (stepsto). section -> Array of items.
static func _selected(world: BrickWorld, ids: Array, level: String,
		skip: Dictionary) -> Dictionary:
	# Read only for a part below the level: one of its own section needs none of it.
	var lowest: Dictionary = {}
	var whole: Dictionary = {}
	var read: bool = false
	var out: Dictionary = {}
	var seen: Dictionary = {}
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null or skip.has(brick_id):
			continue
		var path: String = Assemblies.path_of(brick)
		var item: Dictionary = {"brick": brick_id, "step": maxi(brick.step, 0)}
		# A copy built in its parent's steps is no item: its parts are each
		# their own, in the steps of the one round it.
		var section: String = home(world, path)
		if path != level and Assemblies.within(path, level):
			if not read:
				lowest = lowest_under(world, skip)
				whole = _whole_under(world, ids, skip)
				for copy: String in whole.keys():
					if in_parent(world, copy):
						whole.erase(copy)
				read = true
			var copy: String = level
			for segment: String in Assemblies.segments(path).slice(Assemblies.segments(level).size()):
				copy = Assemblies.join(copy, segment)
				if whole.has(copy):
					break
			if whole.has(copy):
				section = home(world, Assemblies.parent_of(copy))
				item = {"unit": copy, "step": maxi(unit_step(world, copy, lowest), 0)}
		var name: String = name_of(item)
		if seen.has(name):
			continue
		seen[name] = true
		if not out.has(section):
			out[section] = []
		(out[section] as Array).append(item)
	return out


## The copies [param ids] hold whole: every path every part under which, at
## any depth, is one of them.
static func _whole_under(world: BrickWorld, ids: Array, skip: Dictionary) -> Dictionary:
	var chosen: Dictionary = {}
	for brick_id: Variant in ids:
		chosen[int(brick_id)] = true
	# 1 for a path all of whose own parts are chosen, 0 for one missing any.
	var by_path: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if not skip.has(brick.id):
			var path: String = Assemblies.path_of(brick)
			by_path[path] = mini(int(by_path.get(path, 1)), int(chosen.has(brick.id)))
	var out: Dictionary = {}
	var up: Dictionary = _up_paths(by_path)
	for path: String in up:
		if int(up[path]) == 1:
			out[path] = true
	return out


## What a move of the selection moves ([method _selected]): its items and
## the same of every other copy of each sub-model they are in, each in its
## own copy's section. A sub-model's steps are its own in every copy: Merge,
## Delete, Earlier and Later change every copy ([method _copies]), a step's
## look is the sub-model's (BookletLooks), and a file writes a sub-model
## once. Up to 2026-11-11 a part moved in one copy of a sub-model placed
## twice moved in that one only: the other kept its steps under the looks
## that went with the first's, a part the model does not show was in
## another step in each, and the file took one (hscheck E3 next_S1_one).
## The same is the part at the same place among its copy's own parts, by
## id, as they were read ([method _copies_alike]); a copy whose parts are
## not those, part for part, keeps its own steps.
static func _moved(world: BrickWorld, ids: Array, level: String, skip: Dictionary) -> Dictionary:
	var picked: Dictionary = _selected(world, ids, level, skip)
	var out: Dictionary = {}
	for section: String in picked:
		out[section] = (picked[section] as Array).duplicate()
	var read: Dictionary = {}
	for section: String in picked:
		var copies: Array = _copies(world, section, skip)
		if copies.size() < 2:
			continue
		if read.is_empty():
			read = _copy_parts(world, skip)
		for copy: String in copies:
			if copy == section:
				continue
			var mine: Array = out.get_or_add(copy, [])
			var named: Dictionary = {}
			for item: Dictionary in mine:
				named[name_of(item)] = true
			for item: Dictionary in picked[section]:
				var twin: Dictionary = _twin(world, item, section, copy, read)
				if not twin.is_empty() and not named.has(name_of(twin)):
					named[name_of(twin)] = true
					mine.append(twin)
	for section: String in out.keys():
		if (out[section] as Array).is_empty():
			out.erase(section)
	return out


## What [method _twin] reads: {"own": each path -> its own parts, by id,
## "paths": every path ([method paths_in]), "lowest": [method lowest_under],
## "alike": what it found of two paths, kept}.
static func _copy_parts(world: BrickWorld, skip: Dictionary) -> Dictionary:
	var own: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if not skip.has(brick.id):
			(own.get_or_add(Assemblies.path_of(brick), []) as Array).append(brick)
	for path: String in own:
		(own[path] as Array).sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool:
			return a.id < b.id)
	return {"own": own, "paths": paths_in(world, skip), "lowest": lowest_under(world, skip),
		"alike": {}}


## [param item], of the copy [param section], as the same of the copy
## [param copy] ([method _moved]): the copy at the same place in it, or the
## part at the same place among the same path's own parts there when those
## are the same parts in the same order. {} when there is none.
static func _twin(world: BrickWorld, item: Dictionary, section: String, copy: String,
		read: Dictionary) -> Dictionary:
	if item.has("unit"):
		var unit: String = copy + str(item["unit"]).substr(section.length())
		if not (read["paths"] as Dictionary).has(unit) or home(world, Assemblies.parent_of(unit)) != copy:
			return {}
		return {"unit": unit, "step": maxi(unit_step(world, unit, read["lowest"]), 0)}
	var brick: BrickWorld.Brick = world.get_brick(int(item["brick"]))
	var path: String = Assemblies.path_of(brick)
	var there: String = copy + path.substr(section.length())
	var own: Dictionary = read["own"]
	var mine: Array = own.get(path, [])
	var theirs: Array = own.get(there, [])
	var alike: Dictionary = read["alike"]
	var pair: String = path + "|" + there
	if not alike.has(pair):
		var same: bool = mine.size() == theirs.size() and home(world, there) == copy
		var n: int = 0
		while same and n < mine.size():
			same = (mine[n] as BrickWorld.Brick).part_id == (theirs[n] as BrickWorld.Brick).part_id
			n += 1
		alike[pair] = same
	if not bool(alike[pair]):
		return {}
	var other: BrickWorld.Brick = theirs[mine.find(brick)]
	return {"brick": other.id, "step": maxi(other.step, 0)}


## The selection moved [param by] steps, earlier or later, within its own
## section: Edit, Move to previous step and Move to next step. A part in
## the first step stays there; one moved on from the last makes a new one,
## right after the step it was in, as [method new_step] makes one: numbered
## after the section's last, it went past a step of only parts the model
## does not show after it, and a part alone in its step was moved on a step
## where the timeline had it stay (hscheck E2 next_B). The steps are those a
## person sees ([method steps_in]): moved by number, a part went into a step
## of only parts the model does not show, and the timeline had it where it
## was (pkreview3's next_3020: "now in step 1"). In every copy of a
## sub-model ([method _moved]).
static func move(world: BrickWorld, ids: Array, by: int, level: String,
		skip: Dictionary = {}) -> Array:
	var undo: Array = []
	var picked: Dictionary = _moved(world, ids, level, skip)
	for section: String in picked:
		var seen: Array = steps_in(world, section, skip)
		var opened: bool = false
		for item: Dictionary in picked[section]:
			var at: int = int(item["step"])
			var to: int = neighbour(seen, at, by)
			if to < 0 and by > 0 and seen.has(at):
				# On from the last step: a new one after it, what is later one on.
				if not opened:
					opened = true
					for other: Dictionary in items_of(world, section, skip):
						if int(other["step"]) > at:
							_put(world, other, int(other["step"]) + 1, undo)
				to = at + 1
			elif to < 0:
				to = maxi(at + by, 0) if not seen.has(at) else at
			_put(world, item, to, undo)
		_tidy(world, section, skip, undo)
	return squash(undo)


## The selection put in step [param to] of [param section], however far
## that is: Studio's step list, where the selection is dragged onto any
## step, and Move to step…. A step it empties is taken out, so the steps
## after it are one fewer. Parts outside [param section] are not moved
## ([method outside] says so first). In every copy of a sub-model
## ([method _moved]).
static func move_to(world: BrickWorld, ids: Array, level: String, section: String, to: int,
		skip: Dictionary = {}) -> Array:
	var undo: Array = []
	var picked: Dictionary = _moved(world, ids, level, skip)
	if not picked.has(section):
		return undo
	for copy: String in _copies(world, section, skip):
		for item: Dictionary in picked.get(copy, []):
			_put(world, item, to, undo)
		_tidy(world, copy, skip, undo)
	return squash(undo)


## How many of the selection's items are in a section other than
## [param section], as [method _selected] reads them: a step of one
## sub-model takes none of another's parts.
static func outside(world: BrickWorld, ids: Array, level: String, section: String,
		skip: Dictionary = {}) -> int:
	var count: int = 0
	var picked: Dictionary = _selected(world, ids, level, skip)
	for other: String in picked:
		if other != section:
			count += (picked[other] as Array).size()
	return count


## A new step of the selection, straight after [param after] (the step the
## timeline is on, in [param after_in]) or else after the latest of the
## steps they were in, and everything later one on: Edit, New step from
## selection. This is how a step is split in two, and how one is put in.
## In every copy of a sub-model ([method _moved]).
static func new_step(world: BrickWorld, ids: Array, level: String,
		after_in: String = "", after: int = -1, skip: Dictionary = {}) -> Array:
	var undo: Array = []
	var picked: Dictionary = _moved(world, ids, level, skip)
	var copies_after: Array = _copies(world, after_in, skip) if after >= 0 else []
	for section: String in picked:
		var mine: Array = picked[section]
		var from: int = after if copies_after.has(section) else -1
		if from < 0:
			for item: Dictionary in mine:
				from = maxi(from, int(item["step"]))
		var chosen: Dictionary = {}
		for item: Dictionary in mine:
			chosen[name_of(item)] = true
		for item: Dictionary in items_of(world, section, skip):
			if int(item["step"]) > from and not chosen.has(name_of(item)):
				_put(world, item, int(item["step"]) + 1, undo)
		for item: Dictionary in mine:
			_put(world, item, from + 1, undo)
		_tidy(world, section, skip, undo)
	return squash(undo)


## The parts put down in [param section] since its last step, made a step
## of their own after it: Edit, Next step (E). A builder following a booklet,
## or writing one, ends each step as Studio's step button does and goes on
## to the next; the parts with no step yet are the ones put down since, and
## in a model with no steps every part so far is the first. A copy of a
## sub-model put on since goes in with them. Returns the undo, empty when
## nothing was put down since the last step.
static func close_step(world: BrickWorld, section: String, skip: Dictionary = {}) -> Array:
	var undo: Array = []
	var last: int = -1
	for item: Dictionary in items_of(world, section, skip):
		last = maxi(last, int(item["step"]))
	for brick: BrickWorld.Brick in world.bricks():
		if brick.step < 0 and not skip.has(brick.id) \
				and home(world, Assemblies.path_of(brick)) == section:
			_put(world, {"brick": brick.id, "step": -1}, last + 1, undo)
	var lowest: Dictionary = lowest_under(world, skip)
	for path: String in paths_in(world, skip):
		if home(world, Assemblies.parent_of(path)) == section \
				and unit_step(world, path, lowest) == -1:
			_put(world, {"unit": path, "step": -1}, last + 1, undo)
	return squash(undo)


## Every copy of the sub-model [param section] is, itself included: a
## change to the steps of one window is a change to the window.
static func _copies(world: BrickWorld, section: String, skip: Dictionary) -> Array:
	if section.is_empty():
		return [""]
	var out: Array = []
	var kind: String = Assemblies.definition(Assemblies.leaf(section))
	var depth: int = Assemblies.segments(section).size()
	for path: String in paths_in(world, skip):
		if Assemblies.segments(path).size() == depth and not in_parent(world, path) \
				and Assemblies.definition(Assemblies.leaf(path)) == kind:
			out.append(path)
	return out


## Step [param step] of [param section] swapped with the one [param by]
## away: the timeline's Earlier and Later.
static func swap(world: BrickWorld, section: String, step: int, by: int,
		skip: Dictionary = {}) -> Array:
	var undo: Array = []
	for copy: String in _copies(world, section, skip):
		var steps: Array = steps_in(world, copy, skip)
		# The step beside it that has anything in it: a file's empty step
		# (a ROTSTEP alone) is no step to change places with.
		var other: int = neighbour(steps, step, by)
		if not steps.has(step) or other < 0:
			continue
		for item: Dictionary in items_of(world, copy, skip):
			if int(item["step"]) == step:
				_put(world, item, other, undo)
			elif int(item["step"]) == other:
				_put(world, item, step, undo)
	return squash(undo)


## Why step [param step] of [param section] cannot change places with the
## one [param by] away (-1 the one before, 1 the one after), or "": the
## step that would go first must not stand on the other, or its parts are
## put down in the air. "Stands on" is read off the parts' boxes: one whose
## foot is on another's top, where its studs are.
static func blocked_swap(world: BrickWorld, section: String, step: int, by: int,
		skip: Dictionary = {}) -> String:
	var other: int = neighbour(steps_in(world, section, skip), step, by)
	if other < 0:
		return ""
	var early: int = mini(step, other)
	var late: int = maxi(step, other)
	var low: Array[AABB] = _boxes_in(world, section, early, skip)
	var high: Array[AABB] = _boxes_in(world, section, late, skip)
	for upper: AABB in high:
		for lower: AABB in low:
			if _stands_on(upper, lower):
				return ("that step cannot go %s: parts of the later step stand on the earlier "
					+ "one's, and would be put down in the air") % ["earlier" if by < 0 else "later"]
	return ""


static func _boxes_in(world: BrickWorld, section: String, step: int,
		skip: Dictionary) -> Array[AABB]:
	var out: Array[AABB] = []
	var units: Array[String] = []
	for item: Dictionary in items_of(world, section, skip):
		if int(item["step"]) != step:
			continue
		if item.has("brick"):
			out.append(_box_of(world, world.get_brick(int(item["brick"]))))
		elif item.has("unit"):
			units.append(str(item["unit"]))
	if not units.is_empty():
		for brick: BrickWorld.Brick in world.bricks():
			if skip.has(brick.id):
				continue
			var path: String = Assemblies.path_of(brick)
			for unit: String in units:
				if path == unit or path.begins_with(unit + "/"):
					out.append(_box_of(world, brick))
					break
	return out


static func _box_of(world: BrickWorld, brick: BrickWorld.Brick) -> AABB:
	var part: Lbm.PartMesh = world.library.mesh_for(brick.part_id) if world.library != null \
		else null
	if part == null:
		return AABB(brick.transform.origin - Vector3(10, 0, 10), Vector3(20, 24, 20))
	return brick.transform * part.bounds


## Whether [param upper] rests on [param lower]: its foot within a stud's
## height of the other's top, over it by more than an edge.
static func _stands_on(upper: AABB, lower: AABB) -> bool:
	var foot: float = upper.position.y
	if foot < lower.end.y - 6.0 or foot > lower.end.y + 0.5 or foot <= lower.position.y + 2.0:
		return false
	var a := Rect2(upper.position.x, upper.position.z, upper.size.x, upper.size.z).grow(-2.0)
	var b := Rect2(lower.position.x, lower.position.z, lower.size.x, lower.size.z).grow(-2.0)
	return a.intersects(b)


## The step [param by] places from [param step] in [param steps] (a
## section's steps in order, steps_in), or -1 at either end.
static func neighbour(steps: Array, step: int, by: int) -> int:
	var at: int = steps.find(step)
	if at < 0 or at + by < 0 or at + by >= steps.size():
		return -1
	return int(steps[at + by])


## Step [param step] of [param section] and the one after it made one:
## the timeline's Merge.
static func merge(world: BrickWorld, section: String, step: int,
		skip: Dictionary = {}) -> Array:
	var undo: Array = []
	for copy: String in _copies(world, section, skip):
		var next: int = neighbour(steps_in(world, copy, skip), step, 1)
		for item: Dictionary in items_of(world, copy, skip):
			if int(item["step"]) == next:
				_put(world, item, step, undo)
		_tidy(world, copy, skip, undo)
	return squash(undo)


## Step [param step] of [param section] taken out, what it put on joining
## the step before it (the one after, for the first): the timeline's
## Delete step. No part is taken off the model. Before and after as a person
## sees the steps ([method steps_in]): by number, the parts went into a step
## of only parts the model does not show, and stayed a step of their own.
static func remove(world: BrickWorld, section: String, step: int,
		skip: Dictionary = {}) -> Array:
	var undo: Array = []
	for copy: String in _copies(world, section, skip):
		var seen: Array = steps_in(world, copy, skip)
		var into: int = neighbour(seen, step, -1)
		if into < 0:
			into = neighbour(seen, step, 1)
		if into < 0:
			into = step - 1 if step > 0 else step + 1
		for item: Dictionary in items_of(world, copy, skip):
			if int(item["step"]) == step:
				_put(world, item, into, undo)
		_tidy(world, copy, skip, undo)
	return squash(undo)
