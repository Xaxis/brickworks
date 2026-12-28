## Sub-assemblies: discrete groups of parts, named, moved as one, nested,
## and copied as instances of one definition — the way a LEGO kit is built
## (two identical wings, bag 3) and the way Studio and LDCad hold a model.
##
## Everything here is read off the bricks themselves. A brick's unit
## (BrickWorld.Brick.unit) is the path of the assemblies it is in, outermost
## first: "Car#1/Wing#2" is the second copy of the definition "Wing", inside
## the first Car. Copies are numbered across the whole model. This is the
## path the booklet reads to build sub-assemblies in callouts (Instructions,
## LdrModel.Placement.unit), so one tree serves both. A brick's group is the
## outermost kind ("Car"), as an opened file and a design have it. A brick
## with a group and no unit — a minifigure, a design's assembly — is that
## group's one copy. Because the path is on the brick, undo, redo, save and
## the timeline carry it without knowing it is a tree.
##
## Nothing about where a copy stands is stored either. Where one copy is
## against another is found by matching their parts (best_match): which
## rigid turn and shift, mirrored or not, lays one on the other. So a copy
## moved, turned or mirrored as a whole needs no bookkeeping, and after an
## edit to one copy the others take the same change, part by part
## (after_edit) — change one wing and the other follows, mirrored.
class_name Assemblies
extends RefCounted

## How far, LDU, a part of a copy a save places by a mirror may lie from
## where the reflection of the first's puts it: none, but what 32-bit
## transforms and a part file's 1/64 LDU keep (Mirror.NEAR). Opened again,
## it is where the reflection puts it, so anything further moves it.
const MIRROR_NEAR := 0.02
## Set on a step of the history whose maker carried its copies' frames in it
## ([method frames_carried]): Sections' break out and put back, which may be
## made twice before the window's follow runs once ([method lines_follow]).
const FRAMES_CARRIED := "frames_carried"

var world: BrickWorld
var builder: Builder
var library: PartLibrary
## The baseplate: never in an assembly.
var scenery: Dictionary = {}
## How far the model stands above its file's coordinates (ModelStore.lift):
## a copy taken apart gives the model its motions in those ([method
## _lines_apart]).
var lift: Callable = func() -> Vector3: return Vector3.ZERO

## The assembly being edited, by path; "" for the model itself. While one
## is entered a click picks out its own parts and the assemblies directly
## inside it, and a part put down goes into it.
var entered: String = ""

signal entered_changed(path: String)
## The tree changed shape or names (not merely moved).
signal changed()

## The last history step after_edit looked at, so it looks once.
var _seen: Dictionary = {}
var _syncing: bool = false
## The bricks under every path (path -> Array of bricks, in the world's
## order): one walk of the model in place of one an assembly asked about.
## Moving all of a 5,025-part set with 160 copies of sub-models walked the
## model twice for each, and then again for each of its copies
## (2026-10-16). While a pass over many assemblies at once holds it
## ([method _begin_pass]) it is kept through the pass's own changes.
## Outside one it is kept while the model and its tree are as they were
## ([member _indexed_as]), and made for a model asked about a second time:
## the pointer on a part of Orthanc asked which sub-assembly a click there
## takes, every step onto another part, and each asking walked all 10,101
## parts, 15 to 24 ms of the frame on a desktop (hover_cost_probe,
## 2026-10-31). A model asked about once is walked once, as before: made
## for every question of an edit that changes the model between them, the
## index, dearer than a walk, took bigmodel_probe's redo of a big set's move
## to 1,233 ms, against 348 and 615 walked and 554 so.
var _under: Dictionary = {}
var _passing: int = 0
var _indexed: bool = false
## What the model was when the index was made, outside a pass, and when a
## question was last answered by a walk: cleared, changed, any part's
## group or unit, the baseplates.
var _indexed_as: Array = []
var _walked_as: Array = []
## Parts walked by passes over the whole model (the index made, the paths
## read, a walk in place of the index), counted so a check can tell a lift
## that read the whole model from one that read what is near it
## ([member ask_read]).
var _model_walked: int = 0
## Parts the copies laid side by side have read ([method _copies_laid]).
var _copies_read: int = 0


# -- paths --------------------------------------------------------------------


static func segments(path: String) -> PackedStringArray:
	return path.split("/", false)


## A brick's place in the tree: its unit, or the one copy of its group.
static func path_of(brick: BrickWorld.Brick) -> String:
	return path_from(brick.group, brick.unit)


static func path_from(group: String, unit: String) -> String:
	if not unit.is_empty():
		return unit
	return "" if group.is_empty() else group + "#1"


## The group a path gives a brick: its outermost kind.
static func group_of(path: String) -> String:
	return "" if path.is_empty() else definition(segments(path)[0])


## "Wing#2" -> "Wing".
static func definition(segment: String) -> String:
	return segment.get_slice("#", 0)


## "Wing#2" -> 2, "Wing" -> 1.
static func copy_of(segment: String) -> int:
	var at: int = segment.find("#")
	return 1 if at < 0 else maxi(segment.substr(at + 1).to_int(), 1)


static func leaf(path: String) -> String:
	var parts: PackedStringArray = segments(path)
	return "" if parts.is_empty() else parts[parts.size() - 1]


static func parent_of(path: String) -> String:
	var at: int = path.rfind("/")
	return "" if at < 0 else path.substr(0, at)


static func join(path: String, segment: String) -> String:
	return segment if path.is_empty() else path + "/" + segment


## Where a copy at [param path] that has no part on the baseplate (one only
## parts on their way, or that the catalogue lacks, are in: BrickWorld
## .held_paths) is after a change that puts each copy where [param carry]
## says (Builder.regroup's): where the nearest copy round it, itself first,
## that the change moves goes, with the rest of its path. One taken apart
## (none) puts it in the one round it; one split leaves it where it was.
static func carried(carry: Callable, path: String) -> String:
	var at: String = path
	var rest: String = ""
	while not at.is_empty():
		var to: Array = carry.call(at)
		if to.is_empty():
			return _joined(parent_of(at), rest)
		if not to.has(at):
			return _joined(str(to[0]), rest)
		if to.size() > 1:
			return path
		rest = _joined(leaf(at), rest)
		at = parent_of(at)
	return path


static func _joined(path: String, rest: String) -> String:
	return path if rest.is_empty() else join(path, rest)


## Whether a brick's group is in the assembly at ``path`` (or is it).
static func within(group: String, path: String) -> bool:
	if path.is_empty():
		return true
	return group == path or group.begins_with(path + "/")


## The assembly directly inside [param at] that [param path] is in, or "".
static func child_of(at: String, path: String) -> String:
	if path == at or not within(path, at):
		return ""
	var rest: String = path.substr(at.length()).trim_prefix("/")
	var first: String = rest.get_slice("/", 0)
	return join(at, first) if not first.is_empty() else ""


## How a person reads an assembly's name, wherever it is said (the status
## line, the inspector, menus, the history, a session's answers): for a file
## someone else wrote the words the Model tab names it by ([member labelled],
## the shell's: "Z Chassis.ldr in m cab.ldr", "a wheels.ldr, 2 of 2"), and
## else by its number, "Wing", "Wing (copy 2)" ([method numbered]). The tab
## no longer said "(copy 2)" while every other place did (APP_UX15 F6).
static func label(path: String) -> String:
	if labelled.is_valid() and not path.is_empty():
		var words: String = str(labelled.call(path))
		if not words.is_empty():
			return words
	return numbered(path)


## A copy by its number: "Wing", "Wing (copy 2)". A model made here is named
## so, and a name a session types in that form is still found.
static func numbered(path: String) -> String:
	var segment: String = leaf(path)
	var copy: int = copy_of(segment)
	return definition(segment) if copy == 1 else "%s (copy %d)" % [definition(segment), copy]


## The shell's words for a copy of the model shown ([method label]): "" for
## a model it has none for.
static var labelled: Callable = Callable()


## The words for a copy where a person reads them (the status line, the path
## over the model, a row's menu, the history): the Model tab's, set by the
## shell (FileModels.copy_said). For someone else's file that is the file's
## name for it and, where it is placed more than once, the one it is in,
## "Z Chassis.ldr in m cab.ldr"; with [param alone] its name only, for a
## step of a path that says where it is already. "" leaves it to [method
## label]: a model made here, whose tree says "Wing (copy 2)" (APP_UX15 F6).
var said_as: Callable = Callable()


## [member said_as]'s words for [param path], or [method label]'s.
func said(path: String, alone: bool = false) -> String:
	if said_as.is_valid() and not path.is_empty():
		var words: String = str(said_as.call(path, alone))
		if not words.is_empty():
			return words
	return label(path)


# -- reading the tree ---------------------------------------------------------


## One assembly in the tree.
class Item extends RefCounted:
	var path: String = ""
	var name: String = ""          ## its definition
	var copy: int = 1
	var parts: int = 0             ## directly in it
	var total: int = 0             ## in it and everything inside it
	var children: Array[Item] = []
	var hidden: int = 0            ## parts of it hidden
	var locked: int = 0            ## parts of it locked


## The model as a tree: the root is the model itself (path ""), its parts
## the loose ones; each child an assembly. Children in name order.
func tree() -> Item:
	var root := Item.new()
	root.name = "Model"
	var by_path: Dictionary = {"": root}
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		var path: String = ""
		var node: Item = root
		root.total += 1
		_tally(root, brick)
		for segment: String in segments(path_of(brick)):
			path = join(path, segment)
			var next: Item = by_path.get(path)
			if next == null:
				next = Item.new()
				next.path = path
				next.name = definition(segment)
				next.copy = copy_of(segment)
				by_path[path] = next
				node.children.append(next)
			next.total += 1
			_tally(next, brick)
			node = next
		node.parts += 1
	_sort(root)
	return root


func _tally(node: Item, brick: BrickWorld.Brick) -> void:
	if builder.lattice.unseen.has(brick.id):
		node.hidden += 1
	if builder.is_locked(brick.id):
		node.locked += 1


static func _sort(node: Item) -> void:
	node.children.sort_custom(func(a: Item, b: Item) -> bool:
		if a.name != b.name:
			return a.name.naturalnocasecmp_to(b.name) < 0
		return a.copy < b.copy)
	for child: Item in node.children:
		_sort(child)


## Every assembly's path, outermost first. Walked once a model
## ([method _model]): the banner over the sub-assembly being edited asks for
## them each time it shows (copies_of), and on Orthanc the walk was 15-29 ms
## of the frame Full came back in from Simple (simple3 T6).
func paths() -> PackedStringArray:
	if _passing > 0:
		_index()
		var listed := PackedStringArray(_under.keys())
		listed.sort()
		return listed
	var model: Array = _model()
	if model == _paths_as:
		return _paths
	var found: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		var path: String = ""
		for segment: String in segments(path_of(brick)):
			path = join(path, segment)
			found[path] = true
	_model_walked += world.brick_count()
	var out := PackedStringArray(found.keys())
	out.sort()
	_paths = out
	_paths_as = model
	return out


## What [method paths] last walked, and the model it was walked for.
var _paths := PackedStringArray()
var _paths_as: Array = []


## Each assembly's own parts by number, "3001,3004", path -> list: what a
## browser check reads the tree by (window.brickworksState.tree).
func parts_by_path() -> Dictionary:
	var found: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		var path: String = path_of(brick)
		if path.is_empty() or scenery.has(brick.id):
			continue
		# Taken out, added to and put back: a packed array in a dictionary
		# is handed out as a copy.
		var listed: PackedStringArray = found.get(path, PackedStringArray())
		listed.append(brick.part_id)
		found[path] = listed
	var out: Dictionary = {}
	for path: String in found:
		var listed: PackedStringArray = found[path]
		listed.sort()
		out[path] = ",".join(listed)
	return out


## Where each assembly's own parts are: path -> the box round their origins.
func own_bounds() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		var path: String = path_of(brick)
		if path.is_empty() or scenery.has(brick.id):
			continue
		var at: Vector3 = brick.transform.origin
		out[path] = (out[path] as AABB).expand(at) if out.has(path) else AABB(at, Vector3.ZERO)
	return out


## The bricks in an assembly and everything inside it.
func bricks_under(path: String) -> Array:
	var out: Array = []
	if path.is_empty():
		return out
	if _passing == 0:
		var model: Array = _model()
		if not (_indexed and model == _indexed_as) and model != _walked_as:
			_walked_as = model
			for brick: BrickWorld.Brick in world.bricks():
				if not scenery.has(brick.id) and within(path_of(brick), path):
					out.append(brick)
			_model_walked += world.brick_count()
			return out
	_index()
	return (_under.get(path, []) as Array).duplicate()


func ids_under(path: String) -> PackedInt64Array:
	var out := PackedInt64Array()
	for brick: BrickWorld.Brick in bricks_under(path):
		out.append(brick.id)
	return out


## The assembly a click on this brick takes, at the level being edited:
## the outermost one inside the entered assembly that holds it; "" when
## the brick is loose at this level, and null when it is outside the
## entered assembly altogether.
func unit_path_of(brick_id: int) -> Variant:
	var brick: BrickWorld.Brick = world.get_brick(brick_id)
	if brick == null:
		return null
	if not within(path_of(brick), entered):
		return null
	if path_of(brick) == entered:
		return ""
	var depth: int = segments(entered).size()
	return join(entered, segments(path_of(brick))[depth])


## What a click on a brick selects: its whole assembly at this level, or
## the brick alone; nothing outside the assembly being edited.
func unit_of(brick_id: int) -> PackedInt64Array:
	var path: Variant = unit_path_of(brick_id)
	if path == null:
		return PackedInt64Array()
	if str(path).is_empty():
		return PackedInt64Array([brick_id])
	return ids_under(str(path))


## The assembly the selection is exactly, if it is one: "" otherwise. At a
## step of the timeline, exactly its parts on show (Builder.shown_only), as a
## click takes it there.
func selected_assembly() -> String:
	var selection: Dictionary = builder.selection
	if selection.is_empty():
		return ""
	# Asked by Properties and the status line of the same selection in one
	# frame: worked out once a change, as SelectionFacts is (perfbulk).
	var key: Array = [builder.selection_revision, selection.size(), builder.history_depth(),
		world.get_instance_id(), world.revision, world.generation(), entered]
	if key == _selected_key:
		return _selected_was
	_selected_was = _selected_now(selection.keys())
	_selected_key = key
	return _selected_was


var _selected_key: Array = []
var _selected_was: String = ""


func _selected_now(ids: Array) -> String:
	var path: Variant = unit_path_of(int(ids[0]))
	if path == null or str(path).is_empty():
		return ""
	# A part selected that a click takes elsewhere is no part under it:
	# none, without walking the model. Each panel asked it of the 296 parts
	# a replace of Orthanc left selected, a walk of 10,101 parts each. A
	# click takes [param path] for a part whose own path is it or inside it
	# (unit_path_of), each path met weighed once; and a few parts spread
	# over the selection asked first, so Select all on a model of many
	# sub-assemblies is answered at once, not after half of it: 10 ms of
	# 10218-1's Ctrl-A, asked twice (perfmap).
	var whole: String = str(path)
	var inside: String = whole + "/"
	var weighed: Dictionary = {}
	var stride: int = maxi(1, ids.size() / 32)
	for pass_stride: int in [stride, 1]:
		for n: int in range(0, ids.size(), pass_stride):
			var brick: BrickWorld.Brick = world.get_brick(int(ids[n]))
			if brick == null:
				return ""
			var own: String = path_of(brick)
			var in_it: Variant = weighed.get(own)
			if in_it == null:
				in_it = own == whole or own.begins_with(inside)
				weighed[own] = in_it
			if not in_it:
				return ""
	var under: PackedInt64Array = builder.shown_only(ids_under(str(path)))
	if under.size() != ids.size():
		return ""
	for brick_id: int in under:
		if not builder.selection.has(brick_id):
			return ""
	return str(path)


## Every other copy of the definition the assembly at ``path`` is a copy
## of, anywhere in the model.
func copies_of(path: String) -> PackedStringArray:
	var name: String = definition(leaf(path))
	var out := PackedStringArray()
	for other: String in paths():
		if other == path or within(other, path) or within(path, other):
			continue
		if definition(leaf(other)) == name:
			out.append(other)
	return out


## A definition name the model has not got ([method names_taken]): "Wing",
## else "Wing 2", "Wing 3" (Names.free_name). [param except], a definition being
## renamed, is not counted: "roof" renamed "Roof" is "Roof".
func unused_name(wanted: String, except: String = "") -> String:
	var taken: Dictionary = names_taken()
	if not except.is_empty() and not _names_besides(except).has(Names.key(except)):
		taken.erase(Names.key(except))
	return Names.free_name(wanted, taken)


## Every name the model defines (Names.key -> true), in one namespace: the
## definition of every copy of a sub-model on the baseplate and every figure,
## of every copy a step or a part not on the baseplate is kept under
## (BrickWorld.unit_steps, held_paths), of every sub-model with its own
## lines (section_lines), the file names those and the model are written
## under (section_files), the pictures its booklet shows, and what the
## file it was opened from holds besides (BrickWorld.names_held: its
## sections kept as the file has them, the parts it carries and what they
## are drawn from, their pictures).
func names_taken() -> Dictionary:
	return names_in(world)


## [method names_taken] of [param world].
static func names_in(world: BrickWorld) -> Dictionary:
	var taken: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		Names.take(brick.group, taken)
		for segment: String in segments(path_of(brick)):
			Names.take(definition(segment), taken)
	for path: Variant in PackedStringArray(world.unit_steps.keys()) \
			+ PackedStringArray(world.held_paths.values()):
		for segment: String in segments(str(path)):
			Names.take(definition(segment), taken)
	for def: Variant in world.section_lines:
		Names.take(str(def), taken)
	# The file names a whole write gives the model and its sub-models: a
	# sub-model taken apart keeps its entry, and takes no name with it
	# (unit_steps 6).
	for def: Variant in world.section_files:
		if str(def).is_empty() or Names.is_taken(str(def), taken):
			Names.take_file(str(world.section_files[def]), taken)
	# A look a sub-model taken apart left takes no name: the next to take it
	# takes its looks' place (unit_steps 6, Builder._brought_down).
	for picture: Variant in world.step_looks.get(BookletLooks.DATA, {}):
		Names.take(str(picture), taken)
	for name: Variant in world.names_held_now():
		Names.take(str(name), taken)
	return taken


## The names the model has but [param def]'s own sub-model: those of every
## other definition, and of anything else under the same name.
func _names_besides(def: String) -> Dictionary:
	var taken: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		Names.take(brick.group, taken)
		for segment: String in segments(path_of(brick)):
			if definition(segment) != def:
				Names.take(definition(segment), taken)
	for name: Variant in world.names_held_now():
		Names.take(str(name), taken)
	return taken


## The next copy of a definition, numbered across the whole model as an
## opened file numbers them: "Wing#1", then "Wing#2".
## A number a copy taken off still holds a step under (BrickWorld.unit_steps,
## kept for its undo) is not given again: a copy pasted would be put on in
## that step, or built in its parent's steps, as the one taken off was.
## Nor one only parts not on the baseplate are in (BrickWorld.held_paths): a
## Sub pasted into a model whose Sub's one part the catalogue lacks went into
## that copy, and a save wrote the two as one (lp2check HB2).
func next_copy(name: String) -> String:
	var highest: int = 0
	for path: String in paths() + PackedStringArray(world.unit_steps.keys()) \
			+ PackedStringArray(world.held_paths.values()):
		for segment: String in segments(path):
			if definition(segment) == name:
				highest = maxi(highest, copy_of(segment))
	return "%s#%d" % [name, highest + 1]


# -- changing the tree --------------------------------------------------------


## Make the selection a new sub-assembly called ``name``, inside the one
## being edited. Assemblies already in the selection go inside it. Returns
## its path, or "" when nothing was selected.
func make(name: String) -> String:
	var ids: Array = builder.selection.keys()
	if ids.is_empty():
		return ""
	var segment: String = unused_name(name) + "#1"
	var path: String = join(entered, segment)
	Language.keep_name(definition(segment))
	var changes: Dictionary = {}
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null or scenery.has(brick_id) or not within(path_of(brick), entered):
			continue
		var rest: String = path_of(brick).substr(entered.length()).trim_prefix("/")
		changes[brick_id] = path if rest.is_empty() else path + "/" + rest
	if changes.is_empty():
		return ""
	# A copy only some of whose parts go in is a copy in each place, numbered
	# apart.
	var numbered: Dictionary = numbered_apart(changes)
	builder.regroup(numbered, "made the sub-assembly %s of %s" % [definition(segment),
		Builder._many(numbered.size())], wrapped(numbered, changes),
		made_steps(PackedStringArray([path])))
	changed.emit()
	return path


## What [method ungroup] last said of the lights and views it moved or let
## go ([method _lines_apart]), for the status bar after "took … apart"; ""
## when it moved none.
var apart_said: String = ""


## Take an assembly apart one level: what was in it is in its parent. A
## copy built in steps of its own has them made its parent's, in the order
## they were built (AuthorSteps.inlined), and the looks of the steps with
## them (BookletLooks.inlined). Its lights go with its parts, and its last
## copy takes its definition's lights and views with it ([method
## _lines_apart]), in the same step.
func ungroup(path: String) -> int:
	apart_said = ""
	if path.is_empty():
		return 0
	var parent: String = parent_of(path)
	var changes: Dictionary = {}
	for brick: BrickWorld.Brick in bricks_under(path):
		var rest: String = path_of(brick).substr(path.length()).trim_prefix("/")
		changes[brick.id] = parent if rest.is_empty() else join(parent, rest)
	if changes.is_empty():
		return 0
	if within(entered, path) and entered != parent:
		leave_to(parent)
	var numbers: Dictionary = AuthorSteps.inlined(world, path, scenery)
	var looks: Dictionary = BookletLooks.inlined(world, path, numbers)
	# Read while the copy is still one, before its parts move.
	var lit: Dictionary = _lines_apart(path)
	var carry: Callable = func(at: String) -> Array:
		if at == path:
			return []
		return [join(parent, at.substr(path.length() + 1))] if within(at, path) else [at]
	if builder.regroup(changes, "took %s apart" % said(path), carry, numbers) > 0:
		if not looks.is_empty():
			builder.extend_last([{"undo": "steplooks", "looks": world.step_looks}])
			world.step_looks = looks
		_lines_gone_apart(lit)
	changed.emit()
	return changes.size()


## Take the parts [param ids] out of the sub-assembly each is in, into the one
## round it: Ungroup with parts picked inside a copy. A copy it leaves empty
## is a copy taken apart, as [method ungroup] takes one ([method
## _lines_apart]): its lights go with its parts into the one round it, its
## last copy's views go, in the same step, and [member apart_said] says so.
## Up to 2026-11-11 its lights and views went silently (lp2check R). Returns
## how many parts moved.
func take_out(ids: Array) -> int:
	apart_said = ""
	var changes: Dictionary = {}
	var leaving: Dictionary = {}    ## a copy -> how many of its own parts leave it
	for brick_id: Variant in ids:
		var brick: BrickWorld.Brick = world.get_brick(int(brick_id))
		if brick == null:
			continue
		var path: String = path_of(brick)
		changes[brick.id] = parent_of(path)
		leaving[path] = int(leaving.get(path, 0)) + 1
	# Its own parts all out, and none inside a copy in it: emptied. Copies
	# emptied are never one inside another, as what leaves one stays in the
	# one round it.
	var emptied: Array = []
	for path: String in leaving:
		if not path.is_empty() and bricks_under(path).size() == int(leaving[path]):
			emptied.append(path)
	# Read while each is still one, before its parts move.
	var lit: Dictionary = {}
	for path: String in emptied:
		var next: Dictionary = _lines_apart(path, lit, emptied)
		lit = next if not next.is_empty() else lit
	var moved: int = builder.regroup(changes, "took %s out of its sub-assembly"
		% Builder._many(changes.size()))
	if moved > 0:
		_lines_gone_apart(lit)
		changed.emit()
	return moved


## What [method _lines_apart] found, made so in the newest step of the
## history, after the parts moved: the lines by definition, the frames it
## gave the copies of one that gains lines, and none for the copies it took
## apart ([method set_lines]); the lights the model gains ("scenelights"),
## and said ([member apart_said]).
func _lines_gone_apart(lit: Dictionary) -> void:
	if lit.is_empty():
		return
	var frames: Dictionary = world.section_frames.duplicate()
	frames.merge(lit["framed"], true)
	for path: String in lit["gone"]:
		frames.erase(path)
	set_lines(builder, lit["lines"], frames)
	if not (lit["lights"] as Array).is_empty():
		builder.extend_last([{"undo": "scenelights", "take": lit["lights"], "put": []}])
		world.scene_lights = world.scene_lights + (lit["lights"] as Array)
	var motions: PackedStringArray = lit.get("motions", PackedStringArray())
	if not motions.is_empty():
		var had: Motions = world.motions.copy() if world.motions != null else Motions.new()
		builder.extend_last([{"undo": "motions", "motions": had}])
		var now: Motions = world.motions.copy() if world.motions != null else Motions.new()
		var read: Motions = Motions.read("\n".join(motions))
		for motion: Motions.Motion in read.list:
			now.put(motion)
		now.unread.append_array(read.unread)
		# Each joint's part found where it stands now, as an open finds them.
		for joint: Motions.Joint in now.joints:
			if joint.by == "part" and world.get_brick(joint.lead) == null:
				joint.lead = Motions.part_at(joint, world, lift.call())
		world.motions = now
	apart_said = lit["said"]


## What taking the copy at [param path] apart does to the lines kept by
## definition (BrickWorld.section_lines), read before its parts move. Each of
## its definition's lights goes with its parts: from the frame its lines are
## in where this copy stands ([method _frame_of]), into the lines of the one
## it is in, in the frame those are in there, or the model's own lights
## (BrickWorld.scene_lights) when that is the model, as many as a model keeps
## (SceneLights.joins). A mirrored copy's go mirrored. One it is in that had
## no lines has its copies framed from now where a save writes each. Its last
## copy takes its definition's lines with it: its views too, as a view of a
## sub-model that is gone frames nothing. [param before] is what one before
## it in the same change found (from its tables on), and [param going] the
## copies that change takes apart. Returns {"lines": the table after,
## "framed": frames given (BrickWorld.section_frames, by path), "gone": the
## copies taken apart, "lights": those the model gains, in the window's
## coordinates, "said": the words for it}, or {} when it has none. Up to
## 2026-11-11 the lines stayed under its name, and a save wrote them in
## whatever next took the name (lpcheck s6, s12); before that, taken apart,
## its lights went unsaid; and up to 2026-11-11 they were placed by where a
## save writes its first copy, not by the frame they were read in, so a copy
## moved before it was taken apart left its light behind (lp2check M), and
## then by a frame found again from its parts, which no mirrored copy lay on:
## a mirrored copy's light landed 120 LDU off its parts, unmirrored (pccheck
## FW3).
func _lines_apart(path: String, before: Dictionary = {}, going: Array = []) -> Dictionary:
	var had: Dictionary = before.get("lines", world.section_lines)
	var def: String = definition(leaf(path))
	if not had.has(def):
		return {}
	var parent: String = parent_of(path)
	var parent_def: String = definition(leaf(parent))
	var framed: Dictionary = (before.get("framed", {}) as Dictionary).duplicate()
	# A copy in hand stands, as it does for lines_follow: put down, it is
	# still one. A copy the same change takes apart does not.
	var others: Array = Array(copies_of(path)).filter(func(other: String) -> bool:
		return not going.has(other))
	var last: bool = others.is_empty() and not _in_hand(builder).has(def)
	# Its definition's file coordinates, in the frame its lines are in here,
	# to the window's, and on to the frame its parent's lines are in there.
	var flip := Transform3D(Basis.from_scale(LdrModel.FLIP), Vector3.ZERO)
	var through: Transform3D = _frame_of(path, framed) * flip
	if not parent.is_empty():
		# The one round it, with no lines yet: each of its copies framed
		# where a save writes it, carried with it from now.
		if not had.has(parent_def) and not framed.has(parent):
			var written: Dictionary = file_frames()
			for copy: String in Array(copies_of(parent)) + [parent]:
				if not world.section_frames.has(copy):
					framed[copy] = (written.get(copy, {}) as Dictionary).get("frame",
						Transform3D.IDENTITY)
		through = flip * _frame_of(parent, framed).affine_inverse() * through
	var lines: Dictionary = had.duplicate()
	var theirs := PackedStringArray(lines.get(parent_def, PackedStringArray()))
	var gained: Array = (before.get("lights", []) as Array).duplicate()
	var motions := PackedStringArray((before.get("motions", PackedStringArray()) as PackedStringArray))
	var moved: int = 0
	var lost: int = 0
	var why: String = ""
	var views: int = 0
	# Its motions go with its parts too, each joint where its part now is:
	# the model's own where it is the model (in its file's coordinates),
	# else the one round it's, named apart from those it has. Up to
	# 2026-11-14 they went with its last copy, and the small observatory
	# taken apart lost all 20 of its lines (s2review e_ungroup).
	var into_file: Transform3D = flip * Transform3D(Basis.IDENTITY, -(lift.call() as Vector3)) \
		* through if parent.is_empty() else through
	var own_motions := PackedStringArray()
	for line: String in had[def]:
		var word: String = _meta_word(line)
		if word.begins_with("MOTION"):
			own_motions.append(Motions.through_line(line, into_file))
			continue
		if word != "LIGHT":
			views += 1 if word == "VIEW" else 0
			continue
		var light: Dictionary = SceneLights.of_line(line)
		var reason: String = "not a light's words" if light.is_empty() else ""
		if reason.is_empty():
			light = SceneLights.through(light, through)
			if parent.is_empty():
				reason = SceneLights.joins(world.scene_lights + gained, light)
				if reason.is_empty():
					gained.append(light)
			else:
				theirs.append(SceneLights.META + JSON.stringify(light))
		if reason.is_empty():
			moved += 1
		else:
			lost += 1
			why = reason
	var taken_motions: int = 0
	if not own_motions.is_empty():
		var named: PackedStringArray = Motions.apart_from(own_motions,
			theirs if not parent.is_empty() else _model_motion_lines() + motions)
		taken_motions = Motions.read("\n".join(named)).list.size()
		if parent.is_empty():
			motions.append_array(named)
		else:
			theirs.append_array(named)
	if not parent.is_empty() and (moved > 0 or taken_motions > 0):
		lines[parent_def] = theirs
	if last:
		lines.erase(def)
	var said := PackedStringArray()
	var was: String = str(before.get("said", ""))
	if not was.is_empty():
		said.append(was)
	if moved > 0:
		said.append("its light went with its parts" if moved == 1
			else "its %d lights went with its parts" % moved)
	if taken_motions > 0:
		said.append("its motion went with its parts" if taken_motions == 1
			else "its %d motions went with its parts" % taken_motions)
	if lost > 0:
		said.append("one of its lights went with it" if lost == 1
			else "%d of its lights went with it" % lost)
		said.append(why)
	if last and views > 0:
		said.append("its saved view went with it" if views == 1
			else "its %d saved views went with it" % views)
	var gone: Array = (before.get("gone", []) as Array) + [path]
	return {"lines": lines, "framed": framed, "gone": gone, "lights": gained,
		"motions": motions, "said": " — ".join(said)}


## The model's own motions as lines, by the names they have: what a copy
## taken apart's are named apart from.
func _model_motion_lines() -> PackedStringArray:
	return world.motions.lines() if world.motions != null else PackedStringArray()


## Where the frame the lines of the sub-model at [param path] are in stands
## for that copy, in the window's coordinates: as [param given] or BrickWorld
## .section_frames has it, carried with the copy since the open by every
## change that moved it; or, for a copy with none (put down since by
## something that carried none), where a save writes it ([method
## file_frames]), as its lines are then written.
func _frame_of(path: String, given: Dictionary = {}) -> Transform3D:
	if given.has(path):
		return given[path]
	if world.section_frames.has(path):
		return world.section_frames[path]
	return (file_frames().get(path, {}) as Dictionary).get("frame", Transform3D.IDENTITY)


## The word after "0 !BRICKWORKS" on [param line] ("LIGHT", "VIEW"), or "".
static func _meta_word(line: String) -> String:
	var words: PackedStringArray = line.strip_edges().replace("\t", " ").split(" ", false, 3)
	return words[2] if words.size() > 2 and words[0] == "0" and words[1] == "!BRICKWORKS" else ""


## Call a definition something else, in every copy of it.
func rename(path: String, wanted: String) -> String:
	var old: String = definition(leaf(path))
	var name: String = wanted.strip_edges().replace("/", "-").replace("#", "")
	if name.is_empty() or name == old:
		return old
	name = unused_name(name, old)
	Language.keep_name(name)
	var changes: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if path_of(brick).is_empty():
			continue
		var parts: PackedStringArray = segments(path_of(brick))
		var touched: bool = false
		for n: int in parts.size():
			if definition(parts[n]) == old:
				parts[n] = "%s#%d" % [name, copy_of(parts[n])]
				touched = true
		if touched:
			changes[brick.id] = "/".join(parts)
	if changes.is_empty():
		return old
	var was_entered: String = entered
	var carry: Callable = func(at: String) -> Array: return [_renamed_path(at, old, name)]
	# Its steps' looks are kept by its name, and so are its own lights and views.
	if builder.regroup(changes, "renamed %s to %s" % [old, name], carry) > 0:
		builder.extend_last(BookletLooks.renamed(world, old, name, true))
		lines_renamed(builder, old, name, true)
	if not was_entered.is_empty():
		_set_entered(_renamed_path(was_entered, old, name))
	# Every copy renamed alike: none changed against another, so none is
	# built again from another. Built again, the blue Tower#2 came back red,
	# its parts new ones made from Tower#1's, and the save wrote it as a
	# sub-model of its own (copyfaults).
	no_copies_follow()
	changed.emit()
	return name


## A sub-model's own lines (BrickWorld.section_lines) of [param from] given
## to [param to] as well, or with [param moved] in their place, in the newest
## step of the history ([method set_lines]), as BookletLooks.renamed carries
## its looks: a rename takes them, a copy made one of its own keeps them.
## [param to] is a name no sub-model has ([method unused_name]), and none
## keeps lines: a sub-model's go with its last copy ([method lines_follow]).
static func lines_renamed(builder: Builder, from: String, to: String, moved: bool) -> void:
	var lines: Dictionary = builder.world.section_lines
	if to.is_empty() or from == to or not lines.has(from):
		return
	var now: Dictionary = lines.duplicate()
	now[to] = PackedStringArray(lines[from])
	if moved:
		now.erase(from)
	# Their frames, by the copies' paths, went with the copies
	# (Builder._carry).
	set_lines(builder, now)


## The world's lines by definition (BrickWorld.section_lines) made [param
## lines], in the newest step of the history (Builder.extend_last). Its undo
## is the table as that step found it, kept once however many of the step's
## changes make them: a step's undos are applied in their order, so with two
## kept the later won, and the Undo of a Sections accept that kept one for
## each of two names left the first one's lights and views out (lpcheck s6).
## A step folded of others (Builder.fold_since) holds theirs newest first,
## and its oldest, put back last, is the table as the first found it.
## [param frames] are where the frame they are in stands for each copy
## (BrickWorld.section_frames, by path), the world's as they are when not
## given: kept only for a copy of a definition that keeps lines, in the same
## undo.
static func set_lines(builder: Builder, lines: Dictionary, frames: Variant = null) -> void:
	var world: BrickWorld = builder.world
	var given: Dictionary = frames if frames is Dictionary else world.section_frames
	var framed: Dictionary = {}
	for path: String in given:
		if lines.has(definition(leaf(path))):
			framed[path] = given[path]
	if lines == world.section_lines and framed == world.section_frames:
		return
	if not _keeps_lines(builder.last_step()):
		builder.extend_last([{"undo": "sectionlines", "lines": world.section_lines,
			"frames": world.section_frames}])
	world.section_lines = lines
	world.section_frames = framed


## Whether history [param step], or one in it, puts the world's lines back
## ([method set_lines]).
static func _keeps_lines(step: Dictionary) -> bool:
	if str(step.get("undo", "")) == "sectionlines":
		return true
	for inner: Variant in step.get("steps", []):
		if inner is Dictionary and _keeps_lines(inner):
			return true
	return false


## After an edit kept in the history, [param step] (Builder.last_step): the
## lines of each sub-model it left no copy of (BrickWorld.section_lines) gone,
## in that step ([method set_lines]), so its Undo puts them back with the
## copy: deleted, cut, taken off over MCP, or every part moved out of it. A
## copy taken apart takes its own ([method ungroup]). A sub-model one of
## [param held] is in (ModelStore's parts on their way and those the
## catalogue lacks, which a save writes in their sub-models) is still there,
## and so is one a copy in hand is of ([method _in_hand]). Cut, the
## clipboard has them for its paste ([method lines_held]).
## Kept under its name, a gone sub-model's lines were written in whatever
## next took the name: a copy pasted from another model, a hose laid, a
## Make, a Sections accept (lpcheck s12).
##
## And the frame each copy's lines are in (BrickWorld.section_frames) moved
## as the step moved that copy, every part of it alike ([method
## frames_moved]): a turn, a tip, a drag, a pose, a session's move. A copy
## no longer in the model takes its frame with it, and its Undo brings both.
## A step that carried its frames itself ([constant FRAMES_CARRIED]) is not
## carried again.
static func lines_follow(builder: Builder, step: Dictionary, held: Array = []) -> void:
	var world: BrickWorld = builder.world
	if world.section_lines.is_empty() or step.is_empty():
		return
	var moves: Dictionary = {} if bool(step.get(FRAMES_CARRIED, false)) else moves_in(builder, step)
	var left: Dictionary = {}
	_left_from(step, left)
	if moves.is_empty() and left.is_empty():
		return
	var frames: Dictionary = frames_moved(world, world.section_frames, moves)
	if left.is_empty():
		set_lines(builder, world.section_lines, frames)
		return
	var standing: Dictionary = _in_hand(builder)
	var stands: Dictionary = _paths_in_hand(builder)
	for brick: BrickWorld.Brick in world.bricks():
		var at: String = ""
		for segment: String in segments(path_of(brick)):
			standing[definition(segment)] = true
			at = join(at, segment)
			stands[at] = true
	for item: Variant in held:
		var placement: LdrModel.Placement = item
		var at: String = ""
		for segment: String in segments(builder.world.held_path(placement)):
			standing[definition(segment)] = true
			at = join(at, segment)
			stands[at] = true
	for path: String in frames.keys():
		if not stands.has(path):
			frames.erase(path)
	var lines: Dictionary = world.section_lines.duplicate()
	for def: String in left:
		if lines.has(def) and not standing.has(def):
			lines.erase(def)
	set_lines(builder, lines, frames)


## How history [param step] moved each part it moved: brick id -> where it
## is now against where the step found it (now times then's inverse), from
## its "move"s, the one undone last (a step's undos run in their order, so
## the last is where it began) giving where it was. A part the step put
## down has no move. Turns, tips, drags, poses and a session's moves are
## each kept so, as one transform of every part they move.
static func moves_in(builder: Builder, step: Dictionary) -> Dictionary:
	var was: Dictionary = {}
	var put: Dictionary = {}
	_moves_from(builder, step, was, put)
	var out: Dictionary = {}
	for brick_id: int in was:
		var brick: BrickWorld.Brick = builder.world.get_brick(brick_id)
		if brick != null and not put.has(brick_id):
			out[brick_id] = brick.transform * (was[brick_id] as Transform3D).affine_inverse()
	return out


static func _moves_from(builder: Builder, step: Dictionary, was: Dictionary, put: Dictionary) -> void:
	match str(step.get("undo", "")):
		"group":
			for inner: Variant in step.get("steps", []):
				if inner is Dictionary:
					_moves_from(builder, inner, was, put)
		"move":
			was[builder._live(int(step["brick"]))] = step["transform"]
		"remove":
			put[builder._live(int(step["brick"]))] = true


## [param frames] (BrickWorld.section_frames: copy path -> where its lines'
## frame stands) with each copy every part of which [param moves] (brick id
## -> how it moved) moved alike moved with it, nested copies too. A copy only
## some of whose parts moved, or not alike, is the same sub-model changed:
## its frame stays. Up to 2026-11-11 a frame was found again from a few of
## its copy's parts wherever they stood, and no match saw a mirrored copy,
## or a turn of one whose parts look the same turned (pccheck FW, FX, FY).
static func frames_moved(world: BrickWorld, frames: Dictionary, moves: Dictionary) -> Dictionary:
	if frames.is_empty() or moves.is_empty():
		return frames
	var how: Dictionary = {}     ## a framed path -> its parts' one move, or null
	for brick: BrickWorld.Brick in world.bricks():
		var at: String = ""
		for segment: String in segments(path_of(brick)):
			at = join(at, segment)
			if not frames.has(at):
				continue
			var moved: Variant = moves.get(brick.id)
			if moved == null:
				how[at] = null
			elif not how.has(at):
				how[at] = moved
			elif how[at] != null and not _alike(how[at], moved):
				how[at] = null
	var out: Dictionary = frames.duplicate()
	for path: String in how:
		if how[path] != null:
			out[path] = (how[path] as Transform3D) * (frames[path] as Transform3D)
	return out


## Each copy's frame (BrickWorld.section_frames) carried as [param moves]
## (brick id -> how it moved) moved its parts, in the newest step of the
## history ([method frames_moved], [method set_lines]): what a move put down
## (Builder._put_carried), a mirror (Builder.mirror_bricks) and a drive kept
## call, as their parts are put down anew, not moved.
static func frames_carried(builder: Builder, moves: Dictionary) -> void:
	var world: BrickWorld = builder.world
	var frames: Dictionary = frames_moved(world, world.section_frames, moves)
	if frames != world.section_frames:
		set_lines(builder, world.section_lines, frames)


## After history [param step]: a section broken out (Sections) that it moved
## whole, every part of it by one slide and nothing else of the model, as a
## person moves the piece they work on somewhere clearer, still goes back
## where it came from. Its record's offset takes the slide, in the same undo;
## its parts' homes stay. Its homes followed the slide (BrickWorld.home_for:
## now less the offset), so a Save wrote it moved and Put back landed it
## there: 21016-1's Base slid up a brick was written into Middle, and could
## not go back (sectrev2 N3). A part of it moved alone, a turn of the whole,
## or a move of the model round it too is a change of the model: its homes
## go with it. Called once each step of the history is made, as [method
## lines_follow] is (ModelStore.looks_follow_edit), and here, not in
## Sections, which the first screen does not load.
static func out_follow(builder: Builder, step: Dictionary) -> void:
	var world: BrickWorld = builder.world
	if world == null or world.broken_out.is_empty() or _takes_out(step):
		return
	var moves: Dictionary = moves_in(builder, step)
	if moves.is_empty():
		return
	var parts: Dictionary = world.out_parts()
	for brick_id: int in moves:
		if not parts.has(brick_id):
			return
	var how: Dictionary = {}     ## section -> its parts' one move, or null
	for brick_id: int in parts:
		if world.get_brick(brick_id) == null:
			continue
		var section: String = parts[brick_id]
		var moved: Variant = moves.get(brick_id)
		if moved == null:
			how[section] = null
		elif not how.has(section):
			how[section] = moved
		elif how[section] != null and not _alike(how[section], moved):
			# Within what the parts' transforms keep of one move: 21016-1's
			# turned roof parts, read back each as now * was⁻¹, differed in
			# the fifth decimal, and its Base slid whole went back slid.
			how[section] = null
	var undo: Array = []
	for section: String in how:
		var by: Variant = how[section]
		if by == null or not _alike(Transform3D(Basis.IDENTITY, (by as Transform3D).origin), by):
			continue
		var record: Dictionary = (world.broken_out[section] as Dictionary).duplicate()
		record["offset"] = (record.get("offset", Vector3.ZERO) as Vector3) + (by as Transform3D).origin
		undo.append({"undo": "sectionout", "path": section, "record": world.broken_out[section]})
		world.broken_out[section] = record
	if not undo.is_empty():
		builder.extend_last(undo)


## Whether history [param step] breaks a section out or puts one back.
static func _takes_out(step: Dictionary) -> bool:
	if str(step.get("undo", "")) == "sectionout":
		return true
	for inner: Variant in step.get("steps", []):
		if inner is Dictionary and _takes_out(inner):
			return true
	return false


## Each copy history [param step] took parts off the model of ("add", which
## puts one back) that has no part on the baseplate now, nor any in hand:
## deleted, cut, or taken off over MCP. Paths, each one round it too.
static func copies_emptied(builder: Builder, step: Dictionary) -> Array:
	var taken: Dictionary = {}
	_taken_from(step, taken)
	if taken.is_empty():
		return []
	var stands: Dictionary = _paths_in_hand(builder)
	for brick: BrickWorld.Brick in builder.world.bricks():
		var at: String = ""
		for segment: String in segments(path_of(brick)):
			at = join(at, segment)
			stands[at] = true
	return taken.keys().filter(func(path: String) -> bool: return not stands.has(path))


static func _taken_from(step: Dictionary, into: Dictionary) -> void:
	match str(step.get("undo", "")):
		"group":
			for inner: Variant in step.get("steps", []):
				if inner is Dictionary:
					_taken_from(inner, into)
		"add":
			var at: String = ""
			for segment: String in segments(path_from(str(step.get("group", "")),
					str(step.get("unit", "")))):
				at = join(at, segment)
				into[at] = true


## Every path of the parts in hand, and each one round it ([method _in_hand]).
static func _paths_in_hand(builder: Builder) -> Dictionary:
	var out: Dictionary = {}
	if not builder.is_carrying():
		return out
	for item: Dictionary in builder.carrying.items:
		var at: String = ""
		for segment: String in segments(path_from(str(item.get("group", "")),
				str(item.get("unit", "")))):
			at = join(at, segment)
			out[at] = true
	return out


## The sub-model of every part in hand (Builder.carrying), and each one it
## is inside: lifted off the model to move it, or a copy to put down.
static func _in_hand(builder: Builder) -> Dictionary:
	var out: Dictionary = {}
	if not builder.is_carrying():
		return out
	for item: Dictionary in builder.carrying.items:
		for segment: String in segments(path_from(str(item.get("group", "")),
				str(item.get("unit", "")))):
			out[definition(segment)] = true
	return out


## For the clipboard (Carry.clipboard_lines): the lights and views of each
## sub-model [param parts] (Carry.gather's) are in, at any depth. Cut, the
## model lets them go with the parts (lines_follow), and a paste brings them
## back, into this model or another.
static func lines_held(world: BrickWorld, parts: Array) -> Dictionary:
	var out: Dictionary = {}
	if world.section_lines.is_empty():
		return out
	for item: Dictionary in parts:
		for segment: String in segments(path_from(str(item.get("group", "")),
				str(item.get("unit", "")))):
			var def: String = definition(segment)
			if world.section_lines.has(def):
				out[def] = PackedStringArray(world.section_lines[def])
	return out


## For the clipboard too (Carry.clipboard_frames): where the frame its lines
## are in stands (BrickWorld.section_frames) for each copy [param parts]
## (Carry.gather's) are in, at any depth, so a paste puts them where the copy
## it puts down stands. [param as_built]: brought home with its parts where
## a section broken out has it, as a Copy gathers them (Carry.gather).
static func frames_held(world: BrickWorld, parts: Array, as_built: bool = false) -> Dictionary:
	var out: Dictionary = {}
	if world.section_frames.is_empty():
		return out
	for item: Dictionary in parts:
		var at: String = ""
		for segment: String in segments(path_from(str(item.get("group", "")),
				str(item.get("unit", "")))):
			at = join(at, segment)
			if world.section_frames.has(at):
				out[at] = _frame_written(world, at) if as_built else world.section_frames[at]
	return out


## Every sub-model [param world] has before a paste: one a part is in, or
## one with lights or views kept. A paste's lines never replace these.
static func definitions_had(world: BrickWorld) -> Dictionary:
	var out: Dictionary = {}
	for def: String in world.section_lines:
		out[def] = true
	for brick: BrickWorld.Brick in world.bricks():
		for segment: String in segments(path_of(brick)):
			out[definition(segment)] = true
	return out


## A paste's step (the newest) takes the lights and views [param carried]
## (lines_held) of each sub-model it put a copy of down: [param pasted] is
## each part's [path in the clipboard, path it was given], the sub-model of
## each segment matched from the leaf up, so one renamed (a figure: "Guard"
## to "Guard 2") takes its own. A sub-model the model [param had]
## (definitions_had) keeps what it had, and what is returned says so where
## the copied ones differed; "" otherwise. Undo takes them out with the
## parts, Redo puts them back. Each copy put down whose lines here are the
## copied ones stands in the frame its copied one stood in ([param frames],
## frames_held's), moved as the paste moved the parts ([param moved],
## Carry.moved): up to 2026-11-11 they kept the frame of the copy copied, and
## a light pasted into another model was written where that copy had been
## (lp2check P). One whose lines here are another model's is in no frame of
## them, and a save writes them in another copy (lines_written).
static func lines_pasted(builder: Builder, carried: Dictionary, pasted: Array,
		had: Dictionary, frames: Dictionary = {}, moved: Transform3D = Transform3D.IDENTITY) -> String:
	var lines: Dictionary = builder.world.section_lines.duplicate()
	var framed: Dictionary = builder.world.section_frames.duplicate()
	var seen: Dictionary = {}
	var put: Dictionary = {}
	var kept := PackedStringArray()
	for pair: Array in pasted:
		var from: PackedStringArray = segments(str(pair[0]))
		var to: PackedStringArray = segments(str(pair[1]))
		for n: int in mini(from.size(), to.size()):
			var was: String = definition(from[from.size() - 1 - n])
			var now: String = definition(to[to.size() - 1 - n])
			if not carried.has(was):
				continue
			if not seen.has(now):
				seen[now] = true
				if not had.has(now):
					lines[now] = PackedStringArray(carried[was])
				elif PackedStringArray(lines.get(now, PackedStringArray())) \
						!= PackedStringArray(carried[was]):
					kept.append("%s here keeps its own lights and views, not the copied ones" % now)
			var copied: String = "/".join(from.slice(0, from.size() - n))
			var copy: String = "/".join(to.slice(0, to.size() - n))
			if not put.has(copy) and frames.has(copied) and PackedStringArray(lines.get(now,
					PackedStringArray())) == PackedStringArray(carried[was]):
				put[copy] = true
				framed[copy] = moved * (frames[copied] as Transform3D)
	set_lines(builder, lines, framed)
	return "; ".join(kept)


## Into [param into], the definition of every copy history [param step] took
## a part off or out of: each part taken off ("add", which puts it back) and
## each moved in the tree ("regroup"), by the path it had.
static func _left_from(step: Dictionary, into: Dictionary) -> void:
	var kind: String = str(step.get("undo", ""))
	if kind == "group":
		for inner: Variant in step.get("steps", []):
			if inner is Dictionary:
				_left_from(inner, into)
		return
	if kind != "add" and kind != "regroup":
		return
	for segment: String in segments(path_from(str(step.get("group", "")),
			str(step.get("unit", "")))):
		into[definition(segment)] = true


## [param model]'s sub-models' own lines (LdrModel.section_lines), by the
## definition their copies are of once laid (LdrModel._assembly_names), as
## BrickWorld.section_lines keeps them.
## And those of a sub-model every copy of which is built in its parent's
## steps, read from the IN block of the copy that carries them
## (LdrModel.within_lines), where no section of its name has its own.
static func lines_of(model: LdrModel) -> Dictionary:
	var out: Dictionary = {}
	if model.section_lines.is_empty() and model.within_lines.is_empty():
		return out
	var names: Dictionary = model._assembly_names()
	for key: String in model.section_lines:
		if names.has(key):
			out[str(names[key])] = PackedStringArray(model.section_lines[key])
	for path: String in model.unit_kept:
		var def: String = definition(leaf(path))
		if not out.has(def) and model.within_lines.has(def):
			out[def] = PackedStringArray(model.within_lines[def])
	return out


## The lines each definition [param instances] (file_frames, each frame in
## the file's coordinates: [param back] of where it stands) writes keeps of
## its own, for LdrModel.write_tree: those of the sub-model its copies are of
## ([param lined]'s BrickWorld.section_lines), a copy written as one of its own
## ("Wing 2") among them. Each in the frame its definition is written in, from
## the one they are in where its first copy written that has one stands
## (BrickWorld.section_frames, carried with it by every change since the
## open): a copy moved, turned, mirrored, pasted into another model, or
## written from somewhere other than where the file had it ([method
## rebased]). This tree's world is the model as it is written, [param lined]
## the one that keeps the lines (ModelStore._text_into: the same one, or the
## one a section broken out is written home from, its frames brought home
## with its parts). Up to 2026-11-11 they were written as read, and a light
## stayed where its copy had been (lp2check P_moved; lpcheck s7_a: another
## tool's file whose first copy is not where the app writes it).
##
## A copy written as one of its own that is in no frame of them (another
## model's Sub pasted in under this one's name: lines_pasted) is written
## without them while a copy in one has them: placed by nothing, they were
## written at the other copy's place, a second light on it. Where no copy has
## a frame of them, they are written as they are kept.
## A copy built in its parent's steps ([param units]: AuthorSteps.IN_PARENT)
## has no section to write them in, nor a frame of one: its definition's are
## [method lines_within]'s.
func lines_written(lined: BrickWorld, instances: Dictionary, back: Transform3D,
		units: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	if lined.section_lines.is_empty():
		return out
	var flip := Transform3D(Basis.from_scale(LdrModel.FLIP), Vector3.ZERO)
	var chosen: Dictionary = {}      ## written name -> [path, its frame or null]
	for path: String in instances:
		var def: String = definition(leaf(path))
		if not lined.section_lines.has(def) or int(units.get(path, 0)) == LdrModel.IN_PARENT:
			continue
		var written: String = str((instances[path] as Dictionary)["def"])
		var frame: Variant = _frame_written(lined, path)
		if not chosen.has(written) or (chosen[written] as Array)[1] == null and frame != null:
			chosen[written] = [path, frame]
	var framed: Dictionary = {}      ## definition -> true, written through a frame
	for written: String in chosen:
		var path: String = (chosen[written] as Array)[0]
		var frame: Variant = (chosen[written] as Array)[1]
		if frame == null:
			continue
		framed[definition(leaf(path))] = true
		var into: Transform3D = flip * ((instances[path] as Dictionary)["frame"] as Transform3D) \
			.affine_inverse() * back
		out[written] = rebased(PackedStringArray(lined.section_lines[definition(leaf(path))]),
			into * (frame as Transform3D) * flip)
	for written: String in chosen:
		var path: String = (chosen[written] as Array)[0]
		var def: String = definition(leaf(path))
		if (chosen[written] as Array)[1] == null and not framed.has(def):
			out[written] = PackedStringArray(lined.section_lines[def])
	return out


## The lines each definition keeps that has no section to write them in,
## every copy of it in [param instances] built in its parent's steps ([param
## units]: AuthorSteps.IN_PARENT): by the copy they are written with -> the
## lines, for LdrModel.write_tree's kept_within, which writes them after the
## first IN line naming that copy. The copy is one a section written builds
## (the model's own, or the copy a definition is written from: a copy in
## another copy of that one is in no line of the file), the first whose lines
## stand in a frame (BrickWorld.section_frames), else the first: and the
## lines are in the coordinates of the section that builds it, as its parts
## are, carried from where their frame stands ([method rebased]). Read again,
## that copy's frame is where that section stands (LdrModel.unit_kept), so a
## second save writes them the same. Up to 2026-11-14 they were written
## nowhere: the small observatory put into a model nobody gave steps lost its
## 20 motion lines at the first save (intomodel3), the castle's north-east
## tower its view (s2review).
func lines_within(lined: BrickWorld, instances: Dictionary, back: Transform3D,
		units: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if lined.section_lines.is_empty():
		return out
	var flip := Transform3D(Basis.from_scale(LdrModel.FLIP), Vector3.ZERO)
	var sectioned: Dictionary = {}   ## a definition one copy of which has a section
	var chosen: Dictionary = {}      ## definition -> [path, its frame or null, its home]
	for path: String in instances:
		var def: String = definition(leaf(path))
		if not lined.section_lines.has(def):
			continue
		if int(units.get(path, 0)) != LdrModel.IN_PARENT:
			sectioned[def] = true
			continue
		var home: String = LdrModel._home_in(path, units)
		if not home.is_empty() and not bool((instances.get(home, {}) as Dictionary).get("master", false)):
			continue
		var frame: Variant = _frame_written(lined, path)
		if not chosen.has(def) or (chosen[def] as Array)[1] == null and frame != null:
			chosen[def] = [path, frame, home]
	for def: String in chosen:
		if sectioned.has(def):
			continue
		var path: String = (chosen[def] as Array)[0]
		var frame: Variant = (chosen[def] as Array)[1]
		var home: String = (chosen[def] as Array)[2]
		if frame == null:
			out[path] = PackedStringArray(lined.section_lines[def])
			continue
		# The section's coordinates: the file's for the model's own, else the
		# frame its definition is written in (write_tree's inverse).
		var into: Transform3D = flip * back if home.is_empty() \
			else flip * ((instances[home] as Dictionary)["frame"] as Transform3D).affine_inverse() * back
		out[path] = rebased(PackedStringArray(lined.section_lines[def]), into * (frame as Transform3D) * flip)
	return out


## Where the frame the lines of the copy at [param path] are in stands, as
## [param lined] keeps it (BrickWorld.section_frames), brought home with its
## parts where a section broken out has it (BrickWorld.home_of); null for a
## copy with none.
static func _frame_written(lined: BrickWorld, path: String) -> Variant:
	var frame: Variant = lined.section_frames.get(path)
	if frame == null:
		return null
	for section: String in lined.broken_out:
		if within(path, section):
			var offset: Vector3 = (lined.broken_out[section] as Dictionary).get("offset", Vector3.ZERO)
			return (frame as Transform3D).translated(-offset)
	return frame


## [param lines], a sub-model's own (LIGHT, VIEW and MOTION...: BrickWorld
## .section_lines), carried by [param through] from the file's coordinates of
## one frame of its definition to another's: each light's place and the way
## it shines (SceneLights.through), each view's point and the way it looks
## (SavedViews.through_line), each motion's joint the place of the part it
## takes hold of (Motions.through_line). As they are where it moves nothing,
## and a line that is not read as one is as it is. Up to 2026-11-14 a motion's
## joint stayed where the file had it: a sub-model brought in and written
## where it was put down, then cut out as a file of its own, found none of its
## joints' parts, and Play moved nothing (s2review drive_steps, live too).
static func rebased(lines: PackedStringArray, through: Transform3D) -> PackedStringArray:
	if through.is_equal_approx(Transform3D.IDENTITY):
		return lines
	var out := PackedStringArray()
	for line: String in lines:
		var word: String = _meta_word(line)
		match word:
			"LIGHT":
				var light: Dictionary = SceneLights.of_line(line)
				out.append(line if light.is_empty()
					else SceneLights.META + JSON.stringify(SceneLights.through(light, through)))
			"VIEW":
				out.append(SavedViews.through_line(line, through))
			_:
				out.append(Motions.through_line(line, through) if word.begins_with("MOTION") else line)
	return out


## Where the frame each sub-model's own lines (BrickWorld.section_lines) are
## in stands for each of its copies, as [param model], the file just laid,
## placed them, the model stood [param up] from where its file has it: every
## copy's reference as the file has it, a mirrored one's reflecting, and
## carried with it from now by every change that moves it. What BrickWorld
## .section_frames keeps from the open (ModelStore._open_into).
func frames_read(model: LdrModel, up: Vector3) -> Dictionary:
	var out: Dictionary = {}
	if world.section_lines.is_empty():
		return out
	var lifted := Transform3D(Basis.IDENTITY, up)
	for path: String in model.unit_frames:
		if world.section_lines.has(definition(leaf(path))):
			out[path] = lifted * (model.unit_frames[path] as Transform3D)
	# A copy built in its parent's steps whose IN block carries them: they are
	# in the coordinates of the section that builds it (LdrModel.unit_kept).
	for path: String in model.unit_kept:
		if world.section_lines.has(definition(leaf(path))) and not out.has(path):
			out[path] = lifted * ((model.unit_kept[path] as Dictionary)["frame"] as Transform3D)
	return out


static func _renamed_path(path: String, old: String, name: String) -> String:
	var parts: PackedStringArray = segments(path)
	for n: int in parts.size():
		if definition(parts[n]) == old:
			parts[n] = "%s#%d" % [name, copy_of(parts[n])]
	return "/".join(parts)


## [param changes] (brick id -> the path it is given, the path below its
## level kept, as [method wrapped] reads them) with each copy they split
## numbered apart: a copy whose parts go to two places or more is a copy in
## each, and each but the first is numbered as [method next_copy] numbers a
## new one, the next after the highest of its definition in the whole model,
## and so is each copy inside it that goes with it. A definition's copies are
## numbered across the whole model, as a file opened again numbers them
## (LdrModel._inline: a number another copy has is not that one's): the
## castle's north-east tower, split among seven sections, was seven
## "north-east tower#1", the file opened again numbered them 1 to 7, and the
## next save wrote it anew (splitname). A copy keeps its number where parts
## of it stay put (the change's own first), else its first piece does.
func numbered_apart(changes: Dictionary) -> Dictionary:
	var highest: Dictionary = {}    ## definition -> the highest number of a copy of it
	for path: String in paths() + PackedStringArray(world.unit_steps.keys()) \
			+ PackedStringArray(world.held_paths.values()):
		for segment: String in segments(path):
			highest[definition(segment)] = maxi(int(highest.get(definition(segment), 0)),
				copy_of(segment))
	var holder: Dictionary = {}     ## a copy's segment -> the path of the copy that has it
	# A copy only parts not on the baseplate are in (BrickWorld.held_paths)
	# stays where the change leaves it as Builder.regroup carries it
	# (Assemblies.carried, by [method wrapped]): with the copy round it that
	# goes whole, so it keeps no number here. Counted as staying, a wing all
	# of whose placed parts went into a section, holding a part the catalogue
	# lacks, was numbered Wing#3 with nothing left at Wing#2, and saved as
	# "Wing 3" (snrev4 N1).
	var staying: Array = []
	var carry: Callable = wrapped(changes)
	for held: Variant in world.held_paths.values():
		if carried(carry, str(held)) == str(held):
			staying.append(str(held))
	for brick: BrickWorld.Brick in world.bricks():
		if str(changes.get(brick.id, path_of(brick))) == path_of(brick):
			staying.append(path_of(brick))
	for path: String in staying:
		var at: String = ""
		for segment: String in segments(path):
			at = join(at, segment)
			if not holder.has(segment):
				holder[segment] = at
	var renumbered: Dictionary = {}  ## a copy's path as asked -> as numbered here
	var out: Dictionary = {}
	for brick_id: int in changes:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		var asked: String = str(changes[brick_id])
		if brick == null or asked == path_of(brick):
			out[brick_id] = asked
			continue
		var was: PackedStringArray = segments(path_of(brick))
		var now: PackedStringArray = segments(asked)
		var kept: int = 0
		while kept < mini(was.size(), now.size()) \
				and was[was.size() - 1 - kept] == now[now.size() - 1 - kept]:
			kept += 1
		var at: String = ""
		for n: int in now.size():
			var segment: String = now[n]
			if n >= now.size() - kept:
				var said: String = "/".join(now.slice(0, n + 1))
				if renumbered.has(said):
					segment = leaf(str(renumbered[said]))
				else:
					if str(holder.get(segment, join(at, segment))) != join(at, segment):
						var def: String = definition(segment)
						highest[def] = int(highest.get(def, 0)) + 1
						segment = "%s#%d" % [def, int(highest[def])]
					holder[segment] = join(at, segment)
					renumbered[said] = join(at, segment)
			at = join(at, segment)
		out[brick_id] = at
	return out


## Where a change that puts parts inside new sub-assemblies ([method make],
## Sections.accept) puts each assembly they were in, as Builder.regroup
## carries what is kept by its path: [param changes] are brick id -> the
## path it is given, the path below its level kept ("Tower#1" in "Keep#1/
## Tower#1"). An assembly some of whose parts stay where they were is split:
## in both places. [param asked]: the change as it was asked, where
## [param changes] numbered its pieces apart ([method numbered_apart]): the
## copies below its level are those of its paths, each numbered as
## [param changes] numbers it. Read before the change.
func wrapped(changes: Dictionary, asked: Dictionary = {}) -> Callable:
	var to: Dictionary = {}         ## path -> {a path it is at after: true}
	var going: Dictionary = {}      ## path -> how many of its parts go
	for brick_id: int in changes:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null:
			continue
		var was: PackedStringArray = segments(path_of(brick))
		var now: PackedStringArray = segments(str(changes[brick_id]))
		var like: PackedStringArray = segments(str(asked.get(brick_id, changes[brick_id])))
		var kept: int = 0
		while kept < mini(was.size(), like.size()) \
				and was[was.size() - 1 - kept] == like[like.size() - 1 - kept]:
			kept += 1
		for n: int in kept:
			var path: String = "/".join(was.slice(0, was.size() - n))
			if not to.has(path):
				to[path] = {}
			(to[path] as Dictionary)["/".join(now.slice(0, now.size() - n))] = true
			going[path] = int(going.get(path, 0)) + 1
	var split: Dictionary = {}
	for path: String in going:
		if bricks_under(path).size() > int(going[path]):
			split[path] = true
	return func(path: String) -> Array:
		if not to.has(path):
			return [path]
		var out: Array = (to[path] as Dictionary).keys()
		if split.has(path):
			out.append(path)
		return out


## The steps of sub-assemblies [param made] from parts of a model with steps
## of its own, as Builder.regroup takes them: each built in the steps of the
## one round it (AuthorSteps.IN_PARENT), so the parts stay in the steps the
## person sees. Built whole, the castle's east wall and tower made one
## sub-assembly moved 2,194 of its 2,497 parts to other steps, and from step
## 53 bricks were put down in the air (unitsteps). In a model with no steps,
## none, and no step an old copy of that name left.
func made_steps(made: PackedStringArray) -> Dictionary:
	var units: Dictionary = {}
	var step: int = AuthorSteps.IN_PARENT if AuthorSteps.any(world, scenery) else -1
	for path: String in made:
		units[path] = step
	return {"units": units}


## A copy cut loose from the others: a definition of its own, so editing it
## no longer changes them.
func make_unique(path: String) -> String:
	if path.is_empty():
		return ""
	var name: String = unused_name(definition(leaf(path)))
	var fresh: String = join(parent_of(path), name + "#1")
	var changes: Dictionary = {}
	for brick: BrickWorld.Brick in bricks_under(path):
		changes[brick.id] = fresh + path_of(brick).substr(path.length())
	var own_steps: bool = not AuthorSteps.in_parent(world, path)
	var carry: Callable = func(at: String) -> Array:
		return [fresh + at.substr(path.length())] if within(at, path) else [at]
	var moved: int = builder.regroup(changes, "made %s a sub-assembly of its own" % said(path),
		carry)
	# Built in steps of its own, it is shown as it was: its steps' looks,
	# kept by the name it had, are its new name's too.
	if own_steps and moved > 0:
		builder.extend_last(BookletLooks.renamed(world, definition(leaf(path)), name, false))
	# And its own lights and views, built in its own steps or not.
	if moved > 0:
		lines_renamed(builder, definition(leaf(path)), name, false)
	if within(entered, path):
		_set_entered(fresh + entered.substr(path.length()))
	changed.emit()
	return fresh


## The definition [param path] passes through twice ("d3" of
## "d1#1/d3#1/d0#1/d3#4"), "" for none: a definition that holds itself, which
## no LDraw file can say. Every way a copy's path is made (a move, a paste, a
## duplicate, a model put in) is refused with one of these (Builder.regroup,
## Builder._put_carried_now).
static func held_twice(path: String) -> String:
	var seen: Dictionary = {}
	for segment: String in segments(path):
		var def: String = definition(segment)
		if seen.has(def):
			return def
		seen[def] = true
	return ""


## Whether putting the copy at [param path] inside [param into] would make a
## definition hold itself: one of [param into]'s, or of a copy it is in, is
## the copy's own or one of a copy inside it. c16r2's fuzz, round 106:
## - d0#1, which holds a d3, moved into d1#1/d3#1: d3 then holds d0 holds d3,
##   and d3's copies disagreed after (writereview #1);
## - then d0#2 moved into d1#1/d3#1/d0#1/d3#4, d0#1 being d0#2's twin: the
##   copies following the move took the copy it went into out with it, four
##   parts nobody moved left their places, and the file reopened standing 16
##   LDU lower (#463).
func into_itself(path: String, into: String) -> bool:
	var round: Dictionary = {}
	for segment: String in segments(into):
		round[definition(segment)] = true
	if round.has(definition(leaf(path))):
		return true
	for inner: String in paths():
		if inner.begins_with(path + "/") and round.has(definition(leaf(inner))):
			return true
	return false


## Put the assembly at ``path`` inside ``into`` (or at the top, ""). What
## dragging a row in the model tree onto another does. Not inside another
## copy of itself ([method into_itself]): Builder.regroup refuses it and
## [member Builder.regroup_refused] says why.
func move_into(path: String, into: String) -> String:
	# Each move's own answer: one refused earlier says nothing of this one.
	builder.regroup_refused = ""
	if path.is_empty() or within(into, path) or parent_of(path) == into:
		return path
	var fresh: String = join(into, leaf(path))
	var changes: Dictionary = {}
	for brick: BrickWorld.Brick in bricks_under(path):
		changes[brick.id] = fresh + path_of(brick).substr(path.length())
	var carry: Callable = func(at: String) -> Array:
		return [fresh + at.substr(path.length())] if within(at, path) else [at]
	# Into a section out, its parts keep their place in the model and go out
	# with it, or nothing moves (Builder.regroup_refused says why).
	if builder.regroup(changes, "put %s in %s" % [said(path),
			"the model" if into.is_empty() else said(into)], carry) == 0 \
			and not builder.regroup_refused.is_empty():
		return path
	# Being edited inside, it is still: the path it is edited by is the new
	# one, as make_unique's is (an old path names nothing now).
	if within(entered, path):
		_set_entered(fresh + entered.substr(path.length()))
	changed.emit()
	return fresh


## Edit inside an assembly: its parts become clickable one by one, and a
## part put down goes into it.
func enter(path: String) -> void:
	if path == entered:
		return
	builder.clear_selection()
	_set_entered(path)


## Back out to the level above, or to the model.
func leave() -> void:
	if entered.is_empty():
		return
	leave_to(parent_of(entered))


func leave_to(path: String) -> void:
	builder.clear_selection()
	_set_entered(path)


func _set_entered(path: String) -> void:
	entered = path
	builder.place_group = path
	entered_changed.emit(path)


## The path a pasted or duplicated part's path becomes: the assembly it was
## in, another copy of the same definition ("Wing#1" pasted is "Wing#2", and
## what is inside it new copies too), inside the assembly being edited. A
## minifigure is another figure ("Guard 2"), as it always was. Loose parts
## pasted while editing go into the assembly. ``renamed`` keeps what this
## paste has given each path, so its parts stay together.
func group_for_copy(path: String, renamed: Dictionary) -> String:
	if renamed.has(path):
		return renamed[path]
	var fresh: String = entered
	if not path.is_empty() and path != entered:
		var parts: PackedStringArray = segments(path)
		# The part of the path below the level being edited, or all of it
		# when it came from somewhere else.
		var depth: int = segments(entered).size() if within(path, entered) else 0
		fresh = entered
		for n: int in range(depth, parts.size()):
			var was: String = "/".join(parts.slice(0, n + 1))
			if renamed.has(was):
				fresh = renamed[was]
				continue
			var kind: String = definition(parts[n])
			if n == depth and _is_figure(was):
				fresh = join(fresh, builder.unused_group(kind) + "#1")
			else:
				fresh = join(fresh, next_copy(kind))
			renamed[was] = fresh
	renamed[path] = fresh
	return fresh


func _is_figure(path: String) -> bool:
	var members: Array = bricks_under(path)
	return not members.is_empty() and Minifig.is_figure(members, library)


# -- copies follow ------------------------------------------------------------


## After an edit made by hand: every assembly it touched that has other
## copies, and those copies given the same change (copies_follow), as part
## of the same undo step. A copy moved, turned or mirrored whole still lies
## on the others exactly, and is left as it is.
func after_edit() -> int:
	if _syncing:
		return 0
	# The edit refused last is still the newest until the model changes: the
	# frame's end hears its parts lifted and put back (Main._edited_soon) as
	# an edit, and is told it was refused, so nothing marks the model changed
	# (flreview F2). Any change after it, an undo or another edit, is asked
	# afresh.
	if not refused.is_empty() and _as_refused():
		return 0
	refused = ""
	var step: Dictionary = builder.last_step()
	# An undo or a redo changed the model by a step whose copies already
	# followed it, inside it (Builder.settled): nothing to follow. Asked
	# again, the undo of a move of everything matched every copy of every
	# sub-model against the others once more, and the step left newest by
	# an undo had its copies built again into it, long after it was made.
	if step.is_empty() or is_same(step, _seen) or is_same(step, builder.settled):
		_keep_redo()
		return 0
	_seen = step
	var followed: Array = copies_follow(step)
	if not refused.is_empty():
		# Some copy could not take it: the edit is not made in any, and
		# leaves no step. The redo it cleared comes back, where it is the
		# one the history had when the app last looked. Parts lifted into hand
		# make no step (Builder._take_into_hand); their put-down is a move,
		# taken back as any other, each part where it stood.
		var why: String = refused
		builder.take_back(_redo_cleared())
		_seen = builder.last_step()
		_keep_redo()
		# Kept through whatever the taking back set off.
		refused = why
		_refused_left = [world.revision, builder.history_depth(), _newest()]
		changed.emit()
		edit_refused.emit(why)
		return 0
	var steps: Array = followed[0]
	if not steps.is_empty():
		# Kept as the follow's, not the person's: a lift's follow takes a twin
		# off, and the put that ends the drag reads that as the follow's to lay
		# again, a twin the person lifted as the person's ([member _follow_took]).
		_mark_followed(steps)
		builder.extend_last(steps)
		# The step as it is kept now: a step of one entry is made a group to
		# take them, a step after_edit had not seen, and asked again it
		# followed the edit a second time (a part put down in one post put
		# two down in the other, copyfaults2).
		_seen = builder.last_step()
		changed.emit()
	_keep_redo()
	return int(followed[1])


## Why the last edit [method after_edit] or [method copies_follow] looked at
## was not made, in the person's words; "" when it was. A sub-model's copies
## are one definition, as Studio and LeoCAD hold them: an edit to one is an
## edit to every one, so it is made in all of them or in none. Not where a
## copy's part it would change is locked (the person's word that it stays,
## "Locked in one copy of Sill: Plate 1 x 2. Unlock it, or use Build › Make
## this copy unique"), nor where a copy has no room for what it would lay
## there, as a part put down by hand has none ("No room in Sill (copy 2):
## Plate 1 x 1 is in the way there. Move it, or use Build › Make this copy
## unique"). Up to swreview (2026-11-15) copies followed through a lock, and
## a follow was laid through whatever stood in the other copy, and saved so.
## A copy's own parts, and what it met where it stood, are not in its way
## ([method _new_blocker]).
var refused: String = ""

## An edit was taken back for [member refused]: the words to say.
signal edit_refused(words: String)

## The model as the edit [member refused] was taken back left it: [the
## world's revision, the history's depth, its newest step].
var _refused_left: Array = []


## Whether the model is as the refused edit's taking back left it.
func _as_refused() -> bool:
	return _refused_left.size() == 3 and world.revision == int(_refused_left[0]) \
		and builder.history_depth() == int(_refused_left[1]) \
		and is_same(_newest(), _refused_left[2])


## The history's newest step, or null with none: the history empty, its
## last_step is a new {} each time it is asked, never the same twice.
func _newest() -> Variant:
	return builder.last_step() if builder.history_depth() > 0 else null

## The history as after_edit last left it, [its depth, its newest step, the
## redo then], for an edit taken back to give back the redo it cleared.
var _redo_kept: Array = []


func _keep_redo() -> void:
	_redo_kept = [builder.history_depth(), builder.last_step(), builder._redo.duplicate()]


## The redo the newest step cleared: what [member _redo_kept] kept, where it
## kept the history one step short of now, under the same step; else none.
func _redo_cleared() -> Array:
	var depth: int = builder.history_depth()
	if _redo_kept.size() != 3 or int(_redo_kept[0]) != depth - 1:
		return []
	var under: Dictionary = builder._history[depth - 2] if depth > 1 else {}
	var was: Dictionary = _redo_kept[1]
	return _redo_kept[2] if is_same(was, under) or (was.is_empty() and under.is_empty()) else []


## The newest step changed where parts are in the tree and not one part's
## shape or place (Sections.accept): no copy follows it. Copies a
## file holds that were never alike (31037's, 10179's) were rebuilt from
## one of them when sections were made round them, 1,115 parts of 10179-1
## swapped for others (2026-10-17).
func no_copies_follow() -> void:
	_seen = builder.last_step()


## Every other copy of what [param step] (a history step) changed takes the
## same change, part by part, as every reference to a file's sub-model shows
## a change to it. Returns [history steps, copies that followed]; the caller
## keeps the steps with the change that caused them, newest first, so one
## undo takes back both. Claude's change to a selection gathers into a step
## of its own (Assistant.focus), which after_edit, looking once at the newest
## step, would not see again.
##
## Each copy is laid on the other as both stood before the step, by shape
## ([method best_match]: a sub-model placed in red and in blue differs only
## in the colour it hands its parts of colour 16), and each part of the one
## changed is paired with the part of the other it lay on. That part takes
## the change: a move or a turn moves it; a paint paints it where the two
## were one colour, the part's own, and else it keeps its copy's placing
## colour; a part taken off goes from it; a part put down is put down in it,
## in its placing colour where it went down in this copy's, else in its own;
## a step changed is its step too where the copies share their definition's
## steps (neither is built in the steps of the one round it). Nothing else of
## it changes: its other parts keep their numbers, order, colours, steps and
## lines. Built again whole from the copy changed, a blue post came back red,
## every part a new number, for one part of the red moved a stud or put in
## the next step, and an undo of a paint in a car's wheel left the second
## car with both its old wheels and the new (cfcheck).
##
## A copy the step changed whole (every part moved alike, or moved, turned
## and mirrored so that it lies on itself as it was) is the shape it was, and
## nothing follows it: moving everything matched every copy of every
## sub-model against the others, and on a 4,139-part set that was most of a
## second. Nor does one the step put down whole, a duplicate or a paste:
## Tower#1 duplicated, the blue Tower#2 was built again from the red copy put
## down (copyfaults). A copy the step took parts off and put parts down in is
## not new: a session's edit_model laying Post#1 again where it stood left
## Post#2 as it was, and the save wrote two posts (cfcheck).
##
## Where some copy cannot take it ([method _cannot_take]: a part of it locked,
## or no room for what it lays or moves), nothing follows, [[], 0], and
## [member refused] says why: the caller takes the step back. So too where
## the step changed two copies by hand and they no longer lie on each other
## ([method _unlike_by_hand]): one definition cannot be both.
func copies_follow(step: Dictionary) -> Array:
	refused = ""
	var paths_touched: Dictionary = {}
	for group: String in builder.touched_groups(step):
		var path: String = ""
		for segment: String in segments(group):
			path = join(path, segment)
			paths_touched[path] = true
	# Innermost first: a wheel's copies take a change to the wheel, and the
	# car's copies then find those parts given it already.
	var order: Array = paths_touched.keys()
	order.sort_custom(func(a: String, b: String) -> bool:
		return segments(a).size() > segments(b).size())
	# No copy of any of them, nothing to follow: asked of the model's paths
	# alone first. A replace of Orthanc touched ten sub-models, none with a
	# copy, and each was read out whole for nothing.
	if not _any_copied(order):
		return [[], 0]
	var then: Dictionary = _before(step)
	_follow_took = {}
	_took_by_follow(step, _follow_took)
	var moved: Dictionary = _moved_by(step)
	var units: Dictionary = _units_named(step)
	_from_ensured(step, then, units)
	# Every pair laid first, on the copies as they stood before the step;
	# then every change made. Laid as each changed, a car's copy, its wheels
	# given the change already, no longer lay on the car as it was.
	var plans: Array = []
	## Each copy the step changed in part (not whole): path -> true.
	var in_part: Dictionary = {}
	_syncing = true
	_begin_pass()
	for path: String in order:
		if not moved.is_empty() and _moved_alike(path, moved):
			continue
		var made: Dictionary = _made_in(path, then, units)
		if made.is_empty():
			continue
		in_part[path] = true
		var was: Array = made["then"]
		for other: String in copies_of(path):
			var twin: Array = _content_then(other, then)
			if twin.size() != was.size():
				continue
			var fit: Dictionary = best_match(was, twin)
			if int(fit["score"]) != was.size():
				continue
			var pairs: Dictionary = _laid_on(was, twin, fit)
			if pairs.size() == was.size():
				plans.append([path, other, fit, pairs, made, twin])
	_end_pass()
	var back: Array = []
	var claimed: Dictionary = {}
	var followed: Dictionary = {}
	_fresh_names.clear()
	# A twin taken off loses its lock (Builder.swap_bricks): asked as they were.
	var locked: Dictionary = builder.locked.duplicate()
	for plan: Array in plans:
		var took: Array = _follow(plan, then, units, claimed)
		if not took.is_empty():
			back = took + back
			followed[plan[1]] = true
	# Made in every copy, and then asked of each as it stands, every copy's
	# change among the others: one a copy cannot take is taken back from all
	# of them, and the caller takes back the edit (after_edit).
	refused = _unlike_by_hand(plans, then, in_part)
	if refused.is_empty():
		refused = _cannot_take(back, locked, plans, then)
	if not refused.is_empty():
		for taking: Dictionary in back:
			builder._apply(taking)
		builder.locked = locked
		back = []
		followed.clear()
	# The model changed: read again at the next question.
	_indexed = false
	_syncing = false
	return [back, followed.size()]


## The parts an earlier follow folded into the step being followed took off,
## by number ([method copies_follow] reads them, [method _mark_followed] marks
## them): a lift's follow takes each lifted part's twins off, and the put that
## ends the drag lays the part again in their copies ([method _follow]). A twin
## the person lifted is not among them, and is theirs to put down: read as the
## follow's, both twins dragged along a mirrored copy's axis were each laid
## again in the other copy, beside the one the person put there, and 7 parts
## became 9 (wingreview3 F1).
var _follow_took: Dictionary = {}


## Each of [param steps] (what a follow did) marked "followed", inside groups.
static func _mark_followed(steps: Array) -> void:
	for one: Variant in steps:
		if one is Dictionary:
			(one as Dictionary)["followed"] = true
			_mark_followed((one as Dictionary).get("steps", []))


static func _took_by_follow(step: Dictionary, out: Dictionary) -> void:
	if str(step.get("undo", "")) == "add" and bool(step.get("followed", false)):
		out[int(step.get("was", 0))] = true
	for inner: Variant in step.get("steps", []):
		if inner is Dictionary:
			_took_by_follow(inner, out)


## Why the step cannot stand where it changed two copies of one sub-model by
## hand, each in part, and after the follow they no longer lie on each other
## part for part as they did before it ([param plans], [method
## copies_follow]): the words for [member refused], "" where every such pair
## still does. A sub-model's copies are one definition, and one step cannot
## make it two shapes: both twins of a part dragged a stud along a mirrored
## copy's axis go opposite ways in it, and, three copies or a turned one, the
## follow laid one copy's change into the other and into the third beside its
## own, a part doubled or lost (wingreview3 F2). Both dragged along the axis
## the mirror keeps agree, and go through. Asked only of a copy changed by
## hand ([method _changed_by_hand]): one changed by the follow alone is the
## follow's to make like the rest, which [method _cannot_take] then asks of.
## The ghost says it before the click ([method room_in_copies], its twins).
func _unlike_by_hand(plans: Array, then: Dictionary, in_part: Dictionary) -> String:
	var by_hand: Dictionary = _changed_by_hand(then)
	var now: Dictionary = {}
	for plan: Array in plans:
		var path: String = plan[0]
		var other: String = plan[1]
		if not in_part.has(other) or not by_hand.has(other):
			continue
		for one: String in [path, other]:
			if not now.has(one):
				now[one] = content(one)
		var mine: Array = now[path]
		var theirs: Array = now[other]
		if mine.size() != theirs.size() or _laid_on(mine, theirs, plan[2]).size() != mine.size():
			return unlike_words(path)
	return ""


## Every path the step [param then] reads ([method _before]) changed a part
## in itself, not by a follow folded into it ([member _follow_took]): moved,
## painted or taken off what stood there, or put a part down in it, and each
## path round those: path -> true.
func _changed_by_hand(then: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for brick_id: int in then:
		if _follow_took.has(brick_id):
			continue
		var was: Variant = then[brick_id]
		var at: String = ""
		if was == null:
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			if brick == null:
				continue
			at = path_of(brick)
		else:
			at = path_from(str((was as Dictionary)["group"]), str((was as Dictionary)["unit"]))
		var path: String = ""
		for segment: String in segments(at):
			path = join(path, segment)
			out[path] = true
	return out


## An edit refused for changing two copies of the sub-model at [param path]
## differently in one step ([method _unlike_by_hand]), said, with the two
## ways round it.
func unlike_words(path: String) -> String:
	return "Moved in two copies of %s at once, and differently: move it in one and the others follow, or use Build › Make this copy unique" \
		% definition(leaf(path))


## Why the copies cannot take what their follow did, [param back] the steps
## that take it back (newest first): the words for [member refused], "" when
## they can. A part it changed, took off or put another in place of that is
## locked ([method locked_twins], [param locked] the locks before it); a part
## it moved or put down has no room where it stands now ([method
## _new_blocker]), every other copy's change made round it. [param plans]:
## the copies laid on the edited ones ([method copies_follow]); [param then]:
## the parts the edit changed, as they stood before it ([method _before]).
func _cannot_take(back: Array, locked: Dictionary, plans: Array = [],
		then: Dictionary = {}) -> String:
	if back.is_empty():
		return ""
	var steps: Array = []
	_flattened(back, steps)
	var changed: Array = []
	for one: Dictionary in steps:
		match str(one.get("undo", "")):
			"move", "recolor":
				changed.append(int(one["brick"]))
			"add":
				changed.append(int(one.get("was", 0)))
	var held: Array = locked_twins(changed, locked)
	if not held.is_empty():
		for one: Dictionary in steps:
			var brick_id: int = int(one.get("was", one.get("brick", 0)))
			if brick_id != int(held[0]):
				continue
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			var path: String = path_of(brick) if brick != null \
				else path_from(str(one.get("group", "")), str(one.get("unit", "")))
			return lock_words(path, brick.part_id if brick != null else str(one.get("part", "")))
	# Where what the follow changed stood before it: a twin it moved, by the
	# step that moves it back; what it took off, each [its part, where].
	var stood: Dictionary = {}
	var laid: Dictionary = {}
	var gone: Array = []
	for one: Dictionary in steps:
		match str(one.get("undo", "")):
			"move":
				stood[int(one["brick"])] = one["transform"]
			"remove":
				laid[int(one["brick"])] = true
			"add":
				gone.append([str(one.get("part", "")), one.get("transform", Transform3D.IDENTITY)])
	var seen: Dictionary = {}
	for one: Dictionary in steps:
		var kind: String = str(one.get("undo", ""))
		if kind != "move" and kind != "remove":
			continue
		var brick: BrickWorld.Brick = world.get_brick(int(one["brick"]))
		if brick == null or seen.has(brick.id):
			continue
		seen[brick.id] = true
		var blocker: int = _new_blocker(brick, plans, then, stood, laid, gone)
		if blocker != 0:
			return room_words(path_of(brick), blocker)
	return ""


## What is in the way of [param brick], a part of a copy the follow moved or
## put down, where it stands now: 0 for nothing, else as [method in_the_way]
## says it. Asked as a part put there by hand is, but for two things a
## builder never meant to change (flfix):
## - its own copy, the copy of the edited sub-model it is in: that copy is laid
##   on the edited one whole, so what its parts do to each other the edited
##   part's own check judged already. Asked again, a tilted copy's parts, its
##   cover drawn a cell off the edited one's, met each other where the edited
##   copy's did not: a tap lifted a plate in 10030 was refused by the grille
##   beside its twin;
## - a part outside it that it met already where it stood, where it now shares
##   no more cells with it than it did. Sets put parts into each other: an
##   axle of 10179 stands through a 2 x 12 plate of another sub-model in each
##   of its seven copies, and a lift of one plate was refused in all of them.
## A part it meets anew, or meets deeper, is in its way, as by hand.
func _new_blocker(brick: BrickWorld.Brick, plans: Array, then: Dictionary, stood: Dictionary,
		laid: Dictionary, gone: Array) -> int:
	var skip: Dictionary = _own_copy(path_of(brick), plans, laid)
	var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id)
	var mine := PackedInt32Array()
	var grown: bool = false
	var blocker: int = in_the_way(brick.part_id, brick.transform, brick.id, skip)
	while blocker > 0 and mesh != null:
		var theirs_then: PackedInt32Array = _boxes_then(blocker, then, stood, laid)
		if theirs_then.is_empty():
			return blocker
		if mine.is_empty():
			mine = builder.boxes_for(mesh, brick.transform)
		var before: int = 0
		if stood.has(brick.id):
			before = BrickLattice.shared_cells(builder.boxes_for(mesh, stood[brick.id]), theirs_then)
		else:
			# Put down in place of a part the follow took off: what that met.
			for one: Array in gone:
				var was: PackedInt32Array = builder.boxes_for(library.mesh_for(str(one[0])), one[1])
				if BrickLattice.shared_cells(was, mine) > 0:
					before += BrickLattice.shared_cells(was, theirs_then)
		if before == 0 \
				or BrickLattice.shared_cells(mine, builder.lattice.boxes_of(blocker)) > before:
			return blocker
		if not grown:
			skip = skip.duplicate()
			grown = true
		skip[blocker] = true
		blocker = in_the_way(brick.part_id, brick.transform, brick.id, skip)
	return blocker


## The parts of every copy round [param path] that the follow laid on an
## edited copy ([param plans], as [method copies_follow] makes them: each
## other copy's parts as they stood), with what the follow put down in them
## ([param laid]): brick -> true. The outermost such copy is a copy of the
## edited one whole.
func _own_copy(path: String, plans: Array, laid: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var copies: Array = []
	for plan: Array in plans:
		var other: String = plan[1]
		if not within(path, other):
			continue
		copies.append(other)
		for item: Dictionary in plan[5]:
			out[int(item["id"])] = true
	if copies.is_empty():
		return out
	for brick_id: int in laid:
		var put: BrickWorld.Brick = world.get_brick(brick_id)
		if put == null:
			continue
		var at: String = path_of(put)
		for other: String in copies:
			if within(at, other):
				out[brick_id] = true
				break
	return out


## Where [param brick_id] stood before the edit and its follow, as cells:
## where the edit ([param then]) or the follow ([param stood]) moved it from,
## else where it stands. Empty for one either put down.
func _boxes_then(brick_id: int, then: Dictionary, stood: Dictionary,
		laid: Dictionary) -> PackedInt32Array:
	if laid.has(brick_id):
		return PackedInt32Array()
	if then.has(brick_id):
		var was: Variant = then[brick_id]
		if was == null:
			return PackedInt32Array()
		return builder.boxes_for(library.mesh_for(str(was["part"])), was["at"])
	if stood.has(brick_id):
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		return builder.boxes_for(library.mesh_for(brick.part_id), stood[brick_id]) \
			if brick != null else PackedInt32Array()
	return builder.lattice.boxes_of(brick_id)


static func _flattened(steps: Array, into: Array) -> void:
	for one: Variant in steps:
		if not one is Dictionary:
			continue
		if str((one as Dictionary).get("undo", "")) == "group":
			_flattened((one as Dictionary).get("steps", []), into)
		else:
			into.append(one)


## Of [param ids] (parts of copies of a sub-model, and their twins in the
## others), those that are locked, by [param locked] (the builder's locks
## where it is {}). A sub-model's copies are one definition, so a part
## locked in one copy holds its twin in every other as it is: an edit that
## would change it in any copy is made in none (copies_follow), and Find and
## Replace keeps every copy of it as it is (FindReplace.plan).
func locked_twins(ids: Array, locked: Dictionary = {}) -> Array:
	var held: Dictionary = locked if not locked.is_empty() else builder.locked
	return ids.filter(func(brick_id: int) -> bool: return held.has(brick_id))


## Why lifting [param ids] into hand is refused: a part's twin in another
## copy of its sub-model is locked, which the move it ends in would change
## there ([method copies_follow], [method locked_twins]); the words of
## [method lock_words], "" where no twin is. A lift makes no step
## (Builder._take_into_hand), so [method after_edit] asks nothing of it until
## the put-down: since 2026-11-25 a part whose twin was locked was lifted,
## the model marked changed, and refused only when let go, where up to then
## the lift's own step was refused at once (trainreds). Each part is paired
## with its twin as the follow pairs them ([method _laid_on]), in the copies
## of the innermost sub-model round it not lifted whole: one lifted whole is
## moved whole, and the follow changes the copies of the one round it
## ([method _changed_level]). What it read is left in [member ask_read].
func locked_in_copies(ids: Array) -> String:
	ask_read = ASK_READ.duplicate()
	var began: int = Time.get_ticks_usec()
	var walked: int = _model_walked
	var read: int = _copies_read
	var said: String = _locked_in_copies(ids)
	ask_read["us"] = Time.get_ticks_usec() - began
	ask_read["model"] = _model_walked - walked
	ask_read["copy_parts"] += _copies_read - read
	return said


## What the last [method locked_in_copies] read, so a check can hold it to
## what a lift near a lock has to read, which no load on the machine moves
## (reds376): "lift", the lifted parts; "locks", the locked parts;
## "levels", parts of the levels round the lift read to learn whether all
## of one is lifted; "copies", the copies of the level asked laid side by
## side, and "copy_parts", the parts of theirs read (the level's own among
## them, where they are laid afresh); "model", parts walked by passes over
## the whole model (the index made, the paths read), which only the first
## ask after a change makes; and the microseconds of the index, of laying
## the copies, of pairing the lift with each, and of the whole ask.
var ask_read: Dictionary = ASK_READ.duplicate()
const ASK_READ := {"lift": 0, "locks": 0, "levels": 0, "copies": 0, "copy_parts": 0,
	"model": 0, "index_us": 0, "copies_us": 0, "pair_us": 0, "us": 0}


func _locked_in_copies(ids: Array) -> String:
	if builder.locked.is_empty() or ids.is_empty():
		return ""
	var lifting: Dictionary = {}
	for brick_id: Variant in ids:
		lifting[int(brick_id)] = true
	ask_read["lift"] += ids.size()
	# A twin that holds the lift is a locked part left where it stands, in a
	# copy of a sub-model round a lifted part, so it shares that sub-model's
	# definition with a level of the lifted part's path. The few locked parts
	# are read first: a lift none of whose levels is one of theirs (the whole
	# model, every lock in hand; a part far from any lock) reads neither the
	# index nor the copies. On the Titanic (9,205 parts) that was a pass over
	# the whole model a lift, 46 ms warm and 100 cold (reds376).
	var theirs: Dictionary = {}
	for locked_id: Variant in builder.locked:
		var held: BrickWorld.Brick = world.get_brick(int(locked_id))
		if held == null or lifting.has(held.id):
			continue
		for segment: String in segments(path_of(held)):
			theirs[definition(segment)] = true
	ask_read["locks"] += builder.locked.size()
	if theirs.is_empty():
		return ""
	var near: Dictionary = {}
	for brick_id: int in lifting:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null or scenery.has(brick_id):
			continue
		var own: String = path_of(brick)
		if near.has(own):
			continue
		near[own] = false
		for segment: String in segments(own):
			if theirs.has(definition(segment)):
				near[own] = true
				break
	if not near.values().has(true):
		return ""
	var at: int = Time.get_ticks_usec()
	_index()
	ask_read["index_us"] = Time.get_ticks_usec() - at
	# Each level asked once, and each level's parts paired in one go, as the
	# follow pairs them: Orthanc lifted whole asks each sub-model once, where
	# asking a part at a time read its sub-model once a part.
	var whole: Dictionary = {}
	var round_it: Dictionary = {}
	var by_level: Dictionary = {}
	for brick_id: int in lifting:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null or scenery.has(brick_id):
			continue
		var own: String = path_of(brick)
		# The level it is asked at is one of its path's, and none of those is
		# a locked part's sub-model: no copy of that level holds a lock.
		if not near[own]:
			continue
		if not round_it.has(own):
			var up: String = own
			while not up.is_empty() and _all_of(up, lifting, whole):
				up = parent_of(up)
			round_it[own] = up
		var level: String = round_it[own]
		if level.is_empty():
			continue
		if not by_level.has(level):
			by_level[level] = []
		(by_level[level] as Array).append({"part": brick.part_id, "color": brick.color_code,
			"at": brick.transform, "id": brick_id})
	for level: String in by_level:
		at = Time.get_ticks_usec()
		var copies: Array = _copies_laid(level)
		ask_read["copies_us"] += Time.get_ticks_usec() - at
		ask_read["copies"] += copies.size()
		at = Time.get_ticks_usec()
		for copy: Array in copies:
			var other: String = copy[0]
			var then: Array = _read_then(other)
			ask_read["copy_parts"] += then.size()
			var twins: Dictionary = _laid_on(by_level[level], then, copy[1])
			for twin: int in twins.values():
				if builder.locked.has(twin) and not lifting.has(twin):
					ask_read["pair_us"] += Time.get_ticks_usec() - at
					var held: BrickWorld.Brick = world.get_brick(twin)
					return lock_words(other, held.part_id if held != null else "")
		ask_read["pair_us"] += Time.get_ticks_usec() - at
	return ""


## Whether every part of [param level] is among [param ids] (the index's
## lists, [method _index] read first), each level read once a call
## ([param asked], level -> the answer).
func _all_of(level: String, ids: Dictionary, asked: Dictionary) -> bool:
	if asked.has(level):
		return asked[level]
	var all: bool = true
	for brick: BrickWorld.Brick in _under.get(level, []):
		ask_read["levels"] += 1
		if not ids.has(brick.id):
			all = false
			break
	asked[level] = all
	return all


## Why some other copy of the sub-assembly being edited ([member entered])
## has no room for what [method copies_follow] would lay in it for
## [param items] ([part id, where in the world] each: what a click puts down
## into the one edited), in the words its refusal says ([method room_words]);
## "" where every copy has room. Each part goes into every copy laid as that
## copy lies on the edited one, mirrored where it is mirrored, and is asked
## as [method _new_blocker] asks it: that copy's own parts are not in its
## way; the edited copy's parts, what goes down there now and what goes down
## in the other copies are. Asked as the ghost moves (Builder._ask_copies):
## up to wingplace (2026-11-24) only the follow asked, after the click, so the
## ghost said a part fitted, the click put it down, the follow took it
## straight back, and its words were gone in 4 s. Ctrl+D lays a wing's copy
## beside it (ux14) and Shift-M mirrors it there, and a plate put down
## between the two had its mirrored twin on it: the web's assembly flow put
## down nothing.
##
## [param ask]: {"items": [[part id, where, the sub-assembly it goes into
## ([member entered] when not given)], ...], "frame": what the items' places
## are in (the world where not given)} the first time, each asked of the
## copies of the innermost one round it the follow changes in part
## ([method _changed_level]: a copy lifted whole is asked of the one round
## it), and the same Dictionary again until it is answered, as the ask is
## kept in it. Each call goes on for [param budget_us] microseconds at most
## (0, no bound), one step at least, and gives null where it is not done: a
## big hand is asked over several frames, never answered "room" for having
## been cut short. What the hand is ([method _hand_plan]) is read once while
## the same items are asked, under the same clock: a drag's aims move only
## the frame.
func room_in_copies(ask: Dictionary, budget_us: int = 0) -> Variant:
	var items: Array = ask.get("items", [])
	if items.is_empty():
		return ""
	var started: int = Time.get_ticks_usec()
	var plan: Dictionary = _hand_plan(items)
	if not is_same(ask.get("plan"), plan):
		## [part, cells, the copy it goes into] of each part going down so far,
		## the hand's own first, and each one's place in it by the blocks its
		## cells reach ([method _meets]).
		ask.merge({"plan": plan, "down": [], "blocks": {}, "cells": 0, "laid": {}, "next": 0}, true)
	# One step at least each call, so a slow box still gets there.
	var did: int = 0
	var going: Array = plan["going"]
	var by_level: Dictionary = plan["by_level"]
	var level_of: Dictionary = plan["level_of"]
	while int(plan["read"]) < items.size():
		if budget_us > 0 and did > 0 and Time.get_ticks_usec() - started > budget_us:
			return null
		did += 1
		var item: Array = items[int(plan["read"])]
		plan["read"] = int(plan["read"]) + 1
		# As the world puts it down: a retired number is the part that
		# replaced it, where its stub puts it (BrickWorld._place), so a
		# 3023 in hand is a 3023b in the copy and its twins, named so.
		var real: String = library.resolve(str(item[0]))
		var at: Transform3D = (item[1] as Transform3D) * library.moved_by(str(item[0]))
		var into: String = str(item[2]) if item.size() > 2 else entered
		if not level_of.has(into):
			level_of[into] = _changed_level(into)
		var level: String = level_of[into]
		going.append([real, at, level])
		(plan["was"] as Array).append((item[3] as Transform3D) * library.moved_by(str(item[0]))
			if item.size() > 3 and item[3] is Transform3D else null)
		if not level.is_empty():
			if not by_level.has(level):
				by_level[level] = []
			(by_level[level] as Array).append(going.size() - 1)
	if plan["pairs"] == null:
		# Each copy with what goes into it, the newest copy first, as the
		# follow's refusal reads them (copies_follow: back newest first), so
		# the words name the same one.
		var made: Array = []
		for level: String in by_level:
			var copies: Array = _copies_laid(level)
			for c: int in range(copies.size() - 1, -1, -1):
				for k: int in by_level[level]:
					made.append([copies[c], k])
		plan["pairs"] = made
	var pairs: Array = plan["pairs"]
	if pairs.is_empty():
		return ""
	var frame: Transform3D = ask.get("frame", Transform3D.IDENTITY)
	# Both twins of a part in hand, lifted from two copies: each must go where
	# the other, laid by the copies' fit, goes, or the copies are two shapes
	# and the click is refused (_unlike_by_hand). Said before the click: a
	# drag of both along a mirrored copy's axis was green, and put down a
	# part twice in every copy (wingreview3 F1, F2).
	if plan["twins"] == null:
		plan["twins"] = _twins_in_hand(plan)
	for twin: Array in plan["twins"]:
		var one: Array = going[int(twin[0])]
		var mate: Array = going[int(twin[1])]
		var laid: Array = _laid(twin[2], str(one[0]), frame * (one[1] as Transform3D))
		var there: Transform3D = frame * (mate[1] as Transform3D)
		if str(laid[0]) != str(mate[0]) or (laid[1] as Transform3D).origin.distance_to(there.origin) > 0.6 \
				or not _same_place(str(mate[0]), laid[1], there):
			return unlike_words(str(twin[3]))
	var down: Array = ask["down"]
	var blocks: Dictionary = ask["blocks"]
	var laid_already: Dictionary = ask["laid"]
	while int(ask["cells"]) < going.size():
		if budget_us > 0 and did > 0 and Time.get_ticks_usec() - started > budget_us:
			return null
		did += 1
		var one: Array = going[int(ask["cells"])]
		ask["cells"] = int(ask["cells"]) + 1
		var mine: Lbm.PartMesh = library.mesh_for(str(one[0]))
		if mine != null:
			var own: PackedInt32Array = builder.boxes_for(mine, frame * (one[1] as Transform3D))
			_put_down(down, blocks, [str(one[0]), own, str(one[2])], _blocks_of(own))
	while int(ask["next"]) < pairs.size():
		if budget_us > 0 and did > 0 and Time.get_ticks_usec() - started > budget_us:
			return null
		did += 1
		var n: int = int(ask["next"])
		ask["next"] = n + 1
		var copy: Array = pairs[n][0]
		var item: Array = going[int(pairs[n][1])]
		var other: String = copy[0]
		var laid: Array = _laid(copy[1], str(item[0]), frame * (item[1] as Transform3D))
		var at: Transform3D = laid[1]
		var mesh: Lbm.PartMesh = library.mesh_for(str(laid[0]))
		# Laid once in each copy, as _put_already keeps it.
		var key: String = "%s %s %s" % [other, laid[0], str(at.origin.snappedf(0.5))]
		if mesh == null or laid_already.has(key):
			continue
		laid_already[key] = true
		var blocker: int = in_the_way(str(laid[0]), at, 0, copy[2], other)
		# In a copy round this one that lies on the one round the edited copy
		# as the follow lays it, a part is the copy's own (_own_copy).
		if blocker > 0 and _round_out(copy):
			blocker = in_the_way(str(laid[0]), at, 0, copy[2], other)
		if blocker != 0:
			return room_words(other, blocker)
		var cells: PackedInt32Array = builder.boxes_for(mesh, at)
		var reach: Array[Vector3i] = _blocks_of(cells)
		for pass_n: int in 2:
			var met: String = _meets(down, blocks, cells, reach, str(copy[3]))
			if met.is_empty():
				break
			if pass_n == 1 or not _round_out(copy):
				return _room_words_part(other, met)
		_put_down(down, blocks, [str(laid[0]), cells, other], reach)
	return ""


## What [method room_in_copies] reads of a hand once, whatever its frame:
## each item's part as the world puts it down, its place in the hand and its
## level ([method _changed_level]), and the copies each is asked of. Kept
## while the same items are asked and the model, its tree, the lift and the
## level edited are as they were: a drag's every aim moves only the frame,
## and a 200-part hand read afresh at each aim was 4 ms of every frame of the
## drag before the ask's clock began (wingfin, 2026-11-24).
func _hand_plan(items: Array) -> Dictionary:
	var key: Array = _copies_state() + [world.generation(), scenery.size(), entered]
	if _plan.is_empty() or not is_same(_plan["items"], items) or _plan["key"] != key:
		_plan = {"items": items, "key": key, "read": 0, "going": [], "by_level": {},
			"level_of": {}, "pairs": null, "was": [], "twins": null}
	return _plan


var _plan: Dictionary = {}


## The twins in a hand ([method _hand_plan]'s [param plan], read whole):
## parts lifted from two copies of one sub-model that stood on each other,
## as the copies lie ([method _copies_laid]): [the one's index in "going",
## its twin's, the fit from the one's copy to the twin's, the one's copy] each.
## By where each stood when lifted ("was"); none for a hand from one copy.
func _twins_in_hand(plan: Dictionary) -> Array:
	var out: Array = []
	var by_level: Dictionary = plan["by_level"]
	if by_level.size() < 2:
		return out
	var going: Array = plan["going"]
	var was: Array = plan["was"]
	for level: String in by_level:
		for copy: Array in _copies_laid(level):
			var other: String = copy[0]
			if not by_level.has(other):
				continue
			var theirs: Dictionary = {}
			for k: int in by_level[other]:
				if was[k] != null:
					if not theirs.has(going[k][0]):
						theirs[going[k][0]] = []
					(theirs[going[k][0]] as Array).append(k)
			for k: int in by_level[level]:
				if was[k] == null:
					continue
				var laid: Array = _laid(copy[1], str(going[k][0]), was[k])
				for j: int in theirs.get(laid[0], []):
					if (was[j] as Transform3D).origin.distance_to((laid[1] as Transform3D).origin) <= 0.6 \
							and _same_place(str(laid[0]), laid[1], was[j]):
						out.append([k, j, copy[1], level])
						break
	return out


## A side of the blocks [method _put_down] files boxes under, in cells: four
## studs.
const _BLOCK := 4 * BrickLattice.CELLS_PER_STUD


## [param one] ([part, cells, the copy it goes into]) put at the end of
## [param down], and its index filed in [param blocks] under each block its
## cells reach ([param reach], [method _blocks_of]).
static func _put_down(down: Array, blocks: Dictionary, one: Array, reach: Array[Vector3i]) -> void:
	var k: int = down.size()
	down.append(one)
	for block: Vector3i in reach:
		# An Array: a PackedInt32Array taken out of the Dictionary is a copy,
		# and what is put in it never reaches the one kept.
		if blocks.has(block):
			(blocks[block] as Array).append(k)
		else:
			blocks[block] = [k]


## The part of the first of [param down] that shares a cell with
## [param cells], those going into [param copy] or inside it left out; "" for
## none. Asked only of those filed under a block the cells reach
## ([param reach]): each twin laid looked through every part going down, the
## hand's and every twin before it, 60,000 comparisons an aim for a 200-part
## hand and one copy.
static func _meets(down: Array, blocks: Dictionary, cells: PackedInt32Array,
		reach: Array[Vector3i], copy: String) -> String:
	var first: int = -1
	for block: Vector3i in reach:
		var near: Variant = blocks.get(block)
		if near == null:
			continue
		for k: int in near as Array:
			if first >= 0 and k >= first:
				continue
			var one: Array = down[k]
			if not within(str(one[2]), copy) and BrickLattice.shared_cells(cells, one[1]) > 0:
				first = k
	return "" if first < 0 else str((down[first] as Array)[0])


## Each block of [constant _BLOCK] cells a side that [param cells] (boxes of
## six) reaches.
static func _blocks_of(cells: PackedInt32Array) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var seen: Dictionary = {}
	var n: int = 0
	while n < cells.size():
		for x: int in range(floori(cells[n] / float(_BLOCK)), floori((cells[n + 3] - 1) / float(_BLOCK)) + 1):
			for y: int in range(floori(cells[n + 1] / float(_BLOCK)), floori((cells[n + 4] - 1) / float(_BLOCK)) + 1):
				for z: int in range(floori(cells[n + 2] / float(_BLOCK)), floori((cells[n + 5] - 1) / float(_BLOCK)) + 1):
					var block := Vector3i(x, y, z)
					if not seen.has(block):
						seen[block] = true
						out.append(block)
		n += 6
	return out


## [method room_words] for a part not down yet, [param part_id]: one going
## down in this edit, which the follow meets as a part in the way.
func _room_words_part(path: String, part_id: String) -> String:
	var info: PartLibrary.PartInfo = library.parts.get(part_id) if library != null else null
	if info == null:
		return "No room in %s: move what is in the way there, or use Build › Make this copy unique" \
			% said(path)
	return "No room in %s: %s is in the way there. Move it, or use Build › Make this copy unique" \
		% [said(path), PartWords.english(info.name)]


## Each other copy of [param level] (what is in hand goes into it) that lies
## on it part for part, as [method copies_follow] pairs them: [its path, the
## fit (best_match), the
## parts not in its way (brick -> true), the copy round it they are under,
## whether that round was looked for ([method _round_out])]. Read as the
## follow reads them: the copies as they stand, parts in hand among them where
## they stood, in the order the click's follow reads them ([method
## _hand_then]). Read once while the model, its tree and the level being
## edited stay as they are: the ghost asks at every move.
func _copies_laid(level: String) -> Array:
	var key: Array = _copies_state()
	if key != _copies_key:
		_copies_key = key
		_copies_kept = {}
		_rounds_fit.clear()
		_copies_then = _hand_then()
	if _copies_kept.has(level):
		return _copies_kept[level]
	var kept: Array = []
	_copies_kept[level] = kept
	if not _any_copied([level]):
		return kept
	var source: Array = _read_then(level)
	_copies_read += source.size()
	if source.is_empty():
		return kept
	_begin_pass()
	for other: String in copies_of(level):
		var twin: Array = _read_then(other)
		_copies_read += twin.size()
		if twin.size() != source.size():
			continue
		var fit: Dictionary = best_match(source, twin)
		if int(fit["score"]) != source.size() or _laid_on(source, twin, fit).size() != source.size():
			continue
		var own: Dictionary = {}
		for brick_id: int in ids_under(other):
			own[brick_id] = true
		_copies_read += own.size()
		kept.append([other, fit, own, other, false, level])
	_end_pass()
	return kept


## The innermost sub-assembly at or round [param path] that keeps a part
## where it stood, one not in hand: one lifted whole is moved whole, and the
## follow lays nothing in its copies (_made_in: changed whole) but in those of
## the one round it. "" at the model.
func _changed_level(path: String) -> String:
	var level: String = path
	if level.is_empty():
		return level
	# Asked of the index, its lists not copied (bricks_under copies them):
	# 200 parts dragged out of a 2,000-part sub-model asked it 200 times.
	_index()
	while not level.is_empty() and not _keeps_one(level):
		level = parent_of(level)
	return level


## Whether a part of [param level] stands where it stood, out of hand. Parts
## in hand stay the model's (BrickWorld.take_in_hand): up to wingkeep a copy
## lifted whole still counted as kept, and its twins were asked of it.
func _keeps_one(level: String) -> bool:
	var hand: Dictionary = world.hand()
	for brick: BrickWorld.Brick in _under.get(level, []):
		if not hand.has(brick.id):
			return true
	return false


## The parts in hand as they stood, as [method _before] reads the step that
## puts them down (Builder._put_hand_down: a move of each, in the hand's
## order): [method _content_then] lists the copies with them last, in that
## order, as the click's follow does, and best_match takes the first of fits
## that score alike. {} with nothing in hand.
func _hand_then() -> Dictionary:
	var out: Dictionary = {}
	for brick_id: int in world.hand():
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick != null:
			out[brick_id] = {"part": brick.part_id, "color": brick.color_code, "at": brick.transform,
				"group": brick.group, "unit": brick.unit, "step": brick.step, "origin": brick.origin}
	return out


## A copy's parts as [method _copies_laid] reads them: as the follow reads
## them (made["then"], _content_then), in its order too, as best_match picks
## the first of fits that score alike, and a symmetric copy has several.
func _read_then(path: String) -> Array:
	return _content_then(path, _copies_then)


## Widens what is a copy's own ([method _copies_laid]'s entry [param copy])
## to the outermost copy round it that lies on the copy round the edited one
## at that level part for part, as [method _own_copy] has it: a wing in the
## other plane, that plane, laid on this one whole. Looked for only where
## something is in a twin's way, once a copy a model: true where it grew.
func _round_out(copy: Array) -> bool:
	if bool(copy[4]):
		return false
	copy[4] = true
	var levels: Array = []
	var path: String = ""
	var mine: PackedStringArray = segments(str(copy[5]))
	for n: int in mine.size() - 1:
		path = join(path, mine[n])
		levels.append(path)
	var outer: String = ""
	var theirs: PackedStringArray = segments(str(copy[0]))
	for n: int in theirs.size() - 1:
		outer = join(outer, theirs[n])
		for level: String in levels:
			if level != outer and definition(leaf(level)) == definition(leaf(outer)) \
					and _fits_round(level, outer):
				copy[3] = outer
				var own: Dictionary = {}
				for brick_id: int in ids_under(outer):
					own[brick_id] = true
				copy[2] = own
				return true
	return false


## Whether [param outer], a copy of [param level], lies on it part for part
## as [method copies_follow] pairs them, so the follow lays the edit in it
## whole. Asked once a model.
func _fits_round(level: String, outer: String) -> bool:
	var key: String = level + "\n" + outer
	if _rounds_fit.has(key):
		return bool(_rounds_fit[key])
	var fits: bool = false
	if copies_of(level).has(outer):
		var was: Array = _read_then(level)
		var twin: Array = _read_then(outer)
		if not was.is_empty() and twin.size() == was.size():
			_begin_pass()
			var fit: Dictionary = best_match(was, twin)
			fits = int(fit["score"]) == was.size() and _laid_on(was, twin, fit).size() == was.size()
			_end_pass()
	_rounds_fit[key] = fits
	return fits


## What [method _copies_laid] and [method _hand_plan] are kept for: the model,
## its tree, and what is in hand (a part taken into hand or put down moves
## world.revision).
func _copies_state() -> Array:
	return [world.revision, BrickWorld.paths_written, world.brick_count()]


var _copies_key: Array = []
## Level -> its copies ([method _copies_laid]), while [member _copies_key] holds.
var _copies_kept: Dictionary = {}
var _copies_then: Dictionary = {}
var _rounds_fit: Dictionary = {}


## What is in the way of the part [param part_id] at [param at], a copy's
## part as a follow lays it or moves it, as a part put there by hand is
## asked (Builder.room_for: nothing in its way but what it is joined to as
## real parts join, nor below the ground), [param ignore] (the part itself,
## standing there already) and [param skip] (brick -> true) left out: the
## part in the way, -1 for the ground or a part with no shape here, 0 for
## room. [param path]: the copy a part not laid yet goes into, which takes it
## back with the section out it is inside (Builder.joins_section).
func in_the_way(part_id: String, at: Transform3D, ignore: int = 0,
		skip: Dictionary = {}, path: String = "") -> int:
	if builder.room_for(part_id, at, true, false, ignore, skip, true,
			builder.joins_section(path) if ignore == 0 else ""):
		return 0
	return builder.room_blocker if builder.room_blocker != 0 else -1


## An edit refused for [param part_id], a part locked in a copy of the
## sub-model at [param path], said, with the two ways round it: the part
## unlocked, or the copy cut loose by the menu's own command (Build › Make
## this copy unique, Shell's make_unique).
func lock_words(path: String, part_id: String = "") -> String:
	var info: PartLibrary.PartInfo = library.parts.get(part_id) \
		if library != null and not part_id.is_empty() else null
	if info == null:
		return "Locked in one copy of %s: unlock it, or use Build › Make this copy unique" \
			% definition(leaf(path))
	return "Locked in one copy of %s: %s. Unlock it, or use Build › Make this copy unique" \
		% [definition(leaf(path)), PartWords.english(info.name)]


## An edit refused for the copy at [param path], where [param blocker] (a
## brick, or -1 for the ground or a part with no shape) leaves no room for
## what it would lay, said.
func room_words(path: String, blocker: int) -> String:
	if blocker < 0:
		return "No room in %s: it would go below the ground. Move that copy up, or use Build › Make this copy unique" \
			% said(path)
	var brick: BrickWorld.Brick = world.get_brick(blocker)
	var info: PartLibrary.PartInfo = library.parts.get(brick.part_id) if brick != null else null
	if info == null:
		return "No room in %s: move what is in the way there, or use Build › Make this copy unique" \
			% said(path)
	return "No room in %s: %s is in the way there. Move it, or use Build › Make this copy unique" \
		% [said(path), PartWords.english(info.name)]


## What [param undo], AuthorSteps.ensure's for a step edit, gave: the steps
## the model has from it, {"bricks": brick -> its step, "units": copy ->
## its step, or -1 for none}, {} for nothing. Kept with the edit's step as
## "ensured" ([method _from_ensured]).
static func ensured(world: BrickWorld, undo: Array) -> Dictionary:
	if undo.is_empty():
		return {}
	var bricks: Dictionary = {}
	var units: Dictionary = {}
	for entry: Dictionary in undo:
		match str(entry.get("undo", "")):
			"restep":
				var brick: BrickWorld.Brick = world.get_brick(int(entry["brick"]))
				if brick != null:
					bricks[brick.id] = brick.step
			"unitstep":
				units[str(entry["unit"])] = int(world.unit_steps.get(str(entry["unit"]), -1))
	return {"bricks": bricks, "units": units}


## A step edit on a model with no steps of its own gives every part and copy
## the worked-out ones first, in its step (AuthorSteps.ensure, the step's
## "ensured"): the edit starts from those, which are no change it made to
## the other copies. Read as its own, every twin kept the number ensure gave
## it, and a part of one wheel put in a step of its own, or the car's 3001,
## stayed so in that copy alone; saved, every wheel had it (cffix). So
## [param then] ([method _before]) reads each part ensure stepped in that
## step, and [param units] ([method _units_named]) leaves out each copy
## whose step is still ensure's.
func _from_ensured(step: Dictionary, then: Dictionary, units: Dictionary) -> void:
	var ensured: Dictionary = step.get("ensured", {})
	if ensured.is_empty():
		return
	var bricks: Dictionary = ensured["bricks"]
	for brick_id: int in bricks:
		var was: Variant = then.get(brick_id)
		if was is Dictionary:
			(was as Dictionary)["step"] = int(bricks[brick_id])
	var given: Dictionary = ensured["units"]
	for unit: String in given:
		if units.has(unit) and int(world.unit_steps.get(unit, -1)) == int(given[unit]):
			units.erase(unit)


## Each brick [param step] names as it was before it, by its number now, or
## for one it took off the number it had (below 0 where another holds that):
## {"part", "color", "at", "group", "unit", "step", "origin"}, or null for one
## it put down. Read backwards, as an undo carries it out, newest first.
func _before(step: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	_undone_into(step, out, [-1])
	return out


func _undone_into(step: Dictionary, out: Dictionary, unnumbered: Array) -> void:
	var kind: String = str(step.get("undo", ""))
	if kind == "group":
		for inner: Variant in step.get("steps", []):
			if inner is Dictionary:
				_undone_into(inner, out, unnumbered)
		return
	if kind == "add":
		var number: int = int(step.get("was", 0))
		if number <= 0 or out.get(number) != null:
			number = int(unnumbered[0])
			unnumbered[0] = number - 1
		out[number] = {"part": str(step.get("part", "")), "color": int(step.get("color", 0)),
			"at": step.get("transform", Transform3D.IDENTITY), "group": str(step.get("group", "")),
			"unit": str(step.get("unit", "")), "step": int(step.get("step", -1)),
			"origin": world.gone_origin(number) if number > 0 else ""}
		return
	if not step.has("brick") or not kind in ["move", "recolor", "restep", "regroup", "remove"]:
		return
	var brick_id: int = builder._live(int(step["brick"]))
	if not out.has(brick_id):
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		out[brick_id] = null if brick == null else {"part": brick.part_id,
			"color": brick.color_code, "at": brick.transform, "group": brick.group,
			"unit": brick.unit, "step": brick.step, "origin": brick.origin}
	var was: Variant = out[brick_id]
	if was == null:
		return
	match kind:
		"move":
			(was as Dictionary)["at"] = step["transform"]
		"recolor":
			(was as Dictionary)["color"] = int(step["color"])
		"restep":
			(was as Dictionary)["step"] = int(step["step"])
		"regroup":
			(was as Dictionary)["group"] = str(step["group"])
			if step.has("unit"):
				(was as Dictionary)["unit"] = str(step["unit"])
		"remove":
			out[brick_id] = null


## The copies [param step] gives a step of their own ("unitstep"), path ->
## true.
static func _units_named(step: Dictionary, out: Dictionary = {}) -> Dictionary:
	if step.get("undo", "") == "group":
		for inner: Variant in step.get("steps", []):
			if inner is Dictionary:
				_units_named(inner, out)
	elif step.get("undo", "") == "unitstep":
		out[str(step["unit"])] = true
	return out


## The parts of the copy at [param path] as they stood before the step
## [param then] reads ([method _before]), as [method content] lists them:
## those it does not name as they are, and those it does as they were, those
## it took off among them.
func _content_then(path: String, then: Dictionary) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in bricks_under(path):
		if not then.has(brick.id):
			out.append({"part": brick.part_id, "color": brick.color_code, "at": brick.transform,
				"rest": path_of(brick).substr(path.length()).trim_prefix("/"), "id": brick.id,
				"step": brick.step, "origin": brick.origin})
	for brick_id: int in then:
		var was: Variant = then[brick_id]
		if was == null:
			continue
		var at: String = path_from(str(was["group"]), str(was["unit"]))
		if at.is_empty() or not within(at, path):
			continue
		out.append({"part": was["part"], "color": was["color"], "at": was["at"],
			"rest": at.substr(path.length()).trim_prefix("/"), "id": brick_id,
			"step": was["step"], "origin": was["origin"]})
	return out


## What the step [param then] reads ([method _before]) made of the copy at
## [param path]: its parts before ("then", as [method content] lists them)
## and each change to them, "moved", "painted", "stepped" and "regrouped"
## ([before, now] each), "gone" (before), "fresh" (now) and "swapped"
## ([before, now]: one put down where one taken off stood). {} when it
## changed nothing of it, nor the step of any copy inside it ([param units],
## [method _units_named]: those [method _follow] gives the others); when it
## is new, nothing of it there before; when nothing of it is left; and when
## it changed it whole, no part standing where it stood and the copy lying
## on itself as it was.
func _made_in(path: String, then: Dictionary, units: Dictionary = {}) -> Dictionary:
	var now: Array = content(path)
	var was: Array = _content_then(path, then)
	if now.is_empty() or was.is_empty():
		return {}
	var now_of: Dictionary = {}
	for item: Dictionary in now:
		now_of[int(item["id"])] = item
	var made: Dictionary = {"then": was, "moved": [], "painted": [], "stepped": [],
		"regrouped": [], "gone": [], "fresh": [], "swapped": []}
	var standing: int = 0         ## parts before that stand where they stood
	var was_of: Dictionary = {}
	for item: Dictionary in was:
		var brick_id: int = int(item["id"])
		was_of[brick_id] = true
		var here: Variant = now_of.get(brick_id)
		if here == null:
			(made["gone"] as Array).append(item)
			continue
		if not then.has(brick_id):
			standing += 1
			continue
		var pair: Array = [item, here]
		if _alike(item["at"], (here as Dictionary)["at"]):
			standing += 1
		else:
			(made["moved"] as Array).append(pair)
		if int(item["color"]) != int(here["color"]):
			(made["painted"] as Array).append(pair)
		if int(item["step"]) != int(here["step"]):
			(made["stepped"] as Array).append(pair)
		if str(item["rest"]) != str(here["rest"]):
			(made["regrouped"] as Array).append(pair)
	for item: Dictionary in now:
		if not was_of.has(int(item["id"])):
			(made["fresh"] as Array).append(item)
	_swaps_in(made)
	var changed: bool = false
	for kind: String in ["moved", "painted", "stepped", "regrouped", "gone", "fresh", "swapped"]:
		changed = changed or not (made[kind] as Array).is_empty()
	if not changed:
		# A copy inside it put in another step, and nothing else: the wheel
		# the car puts on in its own step, which every car does.
		for unit: String in units:
			if unit != path and within(unit, path):
				return made
		return {}
	if standing == 0 and was.size() == now.size() \
			and int(best_match(was, now)["score"]) == was.size():
		return {}
	return made


## Each part [param made] put down that stands where one it took off stood
## (its middle in the other's box, or the other's in its, in the same copy
## inside), out of "fresh" and "gone" into "swapped" as [before, now]: a part
## replaced, or the same put down again. The nearest first.
func _swaps_in(made: Dictionary) -> void:
	var gone: Array = made["gone"]
	var fresh: Array = made["fresh"]
	if gone.is_empty() or fresh.is_empty():
		return
	var boxes: Array = gone.map(func(item: Dictionary) -> AABB:
		return Later.script(&"SelectionScope").box_of(str(item["part"]), item["at"], library))
	for item: Dictionary in fresh.duplicate():
		var box: AABB = Later.script(&"SelectionScope").box_of(str(item["part"]), item["at"], library)
		var middle: Vector3 = box.get_center()
		var best: int = -1
		for n: int in gone.size():
			var there: AABB = boxes[n]
			if str(gone[n]["rest"]) != str(item["rest"]) or not (there.grow(0.5).has_point(middle)
					or box.grow(0.5).has_point(there.get_center())):
				continue
			if best < 0 or (boxes[best] as AABB).get_center().distance_to(middle) \
					> there.get_center().distance_to(middle):
				best = n
		if best < 0:
			continue
		(made["swapped"] as Array).append([gone[best], item])
		gone.remove_at(best)
		boxes.remove_at(best)
		fresh.erase(item)


## The copy [param plan] names ([path, other, fit, pairs, made, its parts
## before]) given what the step made of the one at path ([method _made_in]),
## part by part. Returns the history steps that take it back, newest first.
## [param claimed]: what each brick has been given by this follow already,
## brick id -> {"at", "color", "step", "path" or "gone": true}, which another
## copy of a copy round it does not give it again; nor what the step itself
## changed of it ([param then]); and "laid" for each part this follow put
## down, which no later plan puts down again ([method _put_already]).
func _follow(plan: Array, then: Dictionary, units: Dictionary, claimed: Dictionary) -> Array:
	var path: String = plan[0]
	var other: String = plan[1]
	var fit: Dictionary = plan[2]
	var pairs: Dictionary = plan[3]
	var made: Dictionary = plan[4]
	var twin: Dictionary = {}       ## its brick -> as it stood before the step
	for item: Dictionary in plan[5]:
		twin[int(item["id"])] = item
	# Copies built in steps of their own share them, as a file writes the
	# sub-model once; one built in the steps of the one round it has its own.
	var shared: bool = not AuthorSteps.in_parent(world, path) \
		and not AuthorSteps.in_parent(world, other)
	var inner: Dictionary = _inner_names(made["then"], pairs, twin)
	var matched: Dictionary = {}    ## parts put down already that this plan has
	var back: Array = []
	for pair: Array in made["moved"]:
		var brick_id: int = int(pairs[int(pair[0]["id"])])
		if _free(brick_id, "at", twin, other, then, claimed):
			var laid: Array = _laid(fit, str(pair[1]["part"]), pair[1]["at"])
			back.push_front(builder._apply({"undo": "move", "brick": brick_id,
				"transform": laid[1]}))
	for pair: Array in made["painted"] + made["swapped"].filter(func(one: Array) -> bool:
			return _put_back(one)):
		var brick_id: int = int(pairs[int(pair[0]["id"])])
		# Its own colour where both copies had it; else the copy's placing
		# colour, which this copy keeps its own of.
		if int(pair[0]["color"]) != int(pair[1]["color"]) \
				and int(twin[brick_id]["color"]) == int(pair[0]["color"]) \
				and _free(brick_id, "color", twin, other, then, claimed):
			back.push_front(builder._apply({"undo": "recolor", "brick": brick_id,
				"color": int(pair[1]["color"])}))
	if shared:
		for pair: Array in made["stepped"] + made["swapped"].filter(func(one: Array) -> bool:
				return _put_back(one)):
			var brick_id: int = int(pairs[int(pair[0]["id"])])
			if int(pair[0]["step"]) != int(pair[1]["step"]) \
					and _free(brick_id, "step", twin, other, then, claimed):
				back.push_front(builder._apply({"undo": "restep", "brick": brick_id,
					"step": int(pair[1]["step"])}))
	for pair: Array in made["regrouped"]:
		var brick_id: int = int(pairs[int(pair[0]["id"])])
		var to: String = _named_in(other, str(pair[1]["rest"]), inner)
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick != null and path_of(brick) != to \
				and _free(brick_id, "path", twin, other, then, claimed):
			back.push_front(builder._apply({"undo": "regroup", "brick": brick_id,
				"group": group_of(to), "unit": to}))
	var off := PackedInt64Array()
	var on: Array = []
	for pair: Array in made["swapped"]:
		var brick_id: int = int(pairs[int(pair[0]["id"])])
		# Its twin taken off by the step itself: a part of a copy picked up
		# from outside it is lifted with its twins (the lift's own follow), and
		# put down where it stood, or a stud along its length, it stands in its
		# own box and reads as swapped. Its twin, off already, was not free to
		# take off, and the new one was laid nowhere: the copy lost the part
		# (room390, Wing#2 left with 2 of its 3). Laid as a part put down is.
		# Only what that follow took ([member _follow_took]): a twin the person
		# lifted too is theirs, put down where they put it.
		var taken: bool = world.get_brick(brick_id) == null and then.get(brick_id) != null \
			and _follow_took.has(brick_id)
		if not taken and (_put_back(pair) or not _free(brick_id, "gone", twin, other, then, claimed)):
			continue
		var was: Dictionary = twin[brick_id]
		var laid: Array = _laid(fit, str(pair[1]["part"]), pair[1]["at"])
		if _put_already(other, laid, then, claimed, matched):
			continue
		if not taken:
			off.append(brick_id)
		# In the colour it is given where both copies had the one it replaces
		# in one colour; else in this copy's colour for it. On the line of the
		# one it replaces where the edited copy's is (a Replace, _swap), else
		# on a line of its own.
		on.append({"part": laid[0], "at": laid[1],
			"color": int(pair[1]["color"]) if int(was["color"]) == int(pair[0]["color"])
				else int(was["color"]),
			"path": _named_in(other, str(pair[1]["rest"]), inner),
			"step": int(pair[1]["step"]) if shared else int(was["step"]),
			"origin": "" if str(pair[1].get("origin", "")).is_empty()
				else str(was.get("origin", ""))})
	for item: Dictionary in made["gone"]:
		var brick_id: int = int(pairs[int(item["id"])])
		if _free(brick_id, "gone", twin, other, then, claimed):
			off.append(brick_id)
	var placing: Array = _placing(made["then"], pairs, twin)
	var votes: Dictionary = {} if shared else _step_votes(made["then"], pairs, twin)
	for item: Dictionary in made["fresh"]:
		var laid: Array = _laid(fit, str(item["part"]), item["at"])
		if _put_already(other, laid, then, claimed, matched):
			continue
		var colour: int = int(item["color"])
		if not placing.is_empty() and colour == int(placing[0]):
			colour = int(placing[1])
		on.append({"part": laid[0], "at": laid[1], "color": colour,
			"path": _named_in(other, str(item["rest"]), inner),
			"step": int(item["step"]) if shared or int(item["step"]) < 0
				else _voted(votes, int(item["step"])), "origin": ""})
	if not off.is_empty() or not on.is_empty():
		var swapped: Array = builder.swap_bricks(off, on)
		for step: Dictionary in swapped:
			if step["undo"] == "remove":
				claimed[int(step["brick"])] = {"laid": true}
		back = swapped + back
	if shared:
		for unit: String in units:
			if unit == path or not within(unit, path):
				continue
			var to: String = _named_in(other, unit.substr(path.length() + 1), inner)
			var kept: bool = world.unit_steps.has(unit)
			var wanted: int = int(world.unit_steps.get(unit, -1))
			if units.has(to) or (world.unit_steps.has(to) == kept
					and int(world.unit_steps.get(to, -1)) == wanted):
				continue
			back.push_front(builder._apply({"undo": "unitstep", "unit": to, "step": wanted,
				"kept": kept}))
	return back


## Whether the part [param laid] ([its part, its place], [method _laid]) is
## down in the copy at [param other] already, put down in this pass: by the
## step [param then] reads (a step folded with what followed it, asked
## again), or by the follow of another copy of a definition it is in, at any
## depth ([param claimed] "laid"). Then this plan has it ([param matched]),
## once. Each edit goes once into each copy of each definition: a 3024 put
## down in Car#1/Wheel#1 went into Car#2/Wheel#3 with the wheel's copies and
## again with the car's, and three deep once more with each copy round it
## (cf2check).
func _put_already(other: String, laid: Array, then: Dictionary, claimed: Dictionary,
		matched: Dictionary) -> bool:
	var at: Transform3D = laid[1]
	for brick: BrickWorld.Brick in bricks_under(other):
		var put: bool = (then.has(brick.id) and then[brick.id] == null) \
			or (claimed.get(brick.id, {}) as Dictionary).has("laid")
		if not put or matched.has(brick.id) or brick.part_id != str(laid[0]) \
				or brick.transform.origin.distance_to(at.origin) > 0.6 \
				or not _same_place(brick.part_id, brick.transform, at):
			continue
		matched[brick.id] = true
		return true
	return false


## Whether [param pair] ([before, now], swapped) is the same part put down
## again where it stood: a paint or a step at most, not a part replaced.
func _put_back(pair: Array) -> bool:
	return str(pair[0]["part"]) == str(pair[1]["part"]) \
		and (pair[0]["at"] as Transform3D).origin.distance_to((pair[1]["at"] as Transform3D).origin) \
			< 0.6 and _same_place(str(pair[0]["part"]), pair[0]["at"], pair[1]["at"])


## Whether the brick [param brick_id] of the copy at [param other] (a part of
## [param twin], as it stood before the step) may be given [param what] by
## this follow: it is still there, the step did not change that of it itself,
## and no copy has given it that already. Taken, it is [param claimed].
func _free(brick_id: int, what: String, twin: Dictionary, other: String, then: Dictionary,
		claimed: Dictionary) -> bool:
	var brick: BrickWorld.Brick = world.get_brick(brick_id)
	var given: Dictionary = claimed.get(brick_id, {})
	if brick == null or given.has("gone") or given.has(what):
		return false
	if then.has(brick_id):
		var was: Dictionary = twin[brick_id]
		var same: bool = true
		match what:
			"at":
				same = _alike(was["at"], brick.transform)
			"color":
				same = int(was["color"]) == brick.color_code
			"step":
				same = int(was["step"]) == brick.step
			"path", "gone":
				same = path_of(brick) == _named_in(other, str(was["rest"]), {})
		if not same:
			return false
	given[what] = true
	claimed[brick_id] = given
	return true


## Where [param at] (a part's place in the copy that changed) lays a part
## [param part] in the other copy by [param fit] ([method best_match]),
## mirrored where the fit is: [its part, its place].
func _laid(fit: Dictionary, part: String, at: Transform3D) -> Array:
	var placed: Dictionary = _mirrored({"part": part, "color": 0, "at": at}) \
		if bool(fit["mirrored"]) else {"part": part, "at": at}
	var laid: Transform3D = (fit["at"] as Transform3D) * (placed["at"] as Transform3D)
	return [str(placed["part"]), Builder._tidy(laid, BrickLattice.is_square_to_grid(laid.basis))]


## Each copy inside the one that changed, by its place there (its parts'
## "rest"), named as the copy it lies on inside the other ([param pairs],
## [param twin]): rest -> rest.
func _inner_names(was: Array, pairs: Dictionary, twin: Dictionary) -> Dictionary:
	var out: Dictionary = {"": ""}
	for item: Dictionary in was:
		var mate: Dictionary = twin[int(pairs[int(item["id"])])]
		var from: PackedStringArray = segments(str(item["rest"]))
		var to: PackedStringArray = segments(str(mate["rest"]))
		if from.size() != to.size():
			continue
		for n: int in from.size():
			out["/".join(from.slice(0, n + 1))] = "/".join(to.slice(0, n + 1))
	return out


## The path in the copy at [param other] of the place [param rest] has in
## the copy that changed, by [param inner] ([method _inner_names]); a copy
## inside it the step made is a new copy inside the other, numbered after
## every copy of its definition, and kept in [param inner] for the next.
func _named_in(other: String, rest: String, inner: Dictionary) -> String:
	if rest.is_empty():
		return other
	var mapped: String = ""
	var key: String = ""
	for segment: String in segments(rest):
		key = join(key, segment)
		if inner.has(key):
			mapped = str(inner[key])
			continue
		if inner.is_empty():
			return join(other, rest)
		var kind: String = definition(segment)
		var number: int = maxi(copy_of(next_copy(kind)), int(_fresh_names.get(kind, 0)) + 1)
		_fresh_names[kind] = number
		mapped = join(mapped, "%s#%d" % [kind, number])
		inner[key] = mapped
	return join(other, mapped)


## The copies a follow has numbered so far, definition -> its highest
## ([method _named_in]): not yet in the model when the next is numbered.
var _fresh_names: Dictionary = {}


## The colour the copy that changed hands its parts of colour 16, and the
## colour the other hands them, read where their parts lay on each other in
## two colours ([param pairs], [param twin]), the commonest such pair: [its,
## the other's], or [] where every part is one colour in both.
func _placing(was: Array, pairs: Dictionary, twin: Dictionary) -> Array:
	var counted: Dictionary = {}
	for item: Dictionary in was:
		var theirs: int = int(twin[int(pairs[int(item["id"])])]["color"])
		if theirs != int(item["color"]):
			var key: Vector2i = Vector2i(int(item["color"]), theirs)
			counted[key] = int(counted.get(key, 0)) + 1
	var best: Variant = null
	for key: Vector2i in counted:
		if best == null or int(counted[key]) > int(counted[best]):
			best = key
	return [] if best == null else [(best as Vector2i).x, (best as Vector2i).y]


## Which step of the other copy each step of the one that changed is, by
## how many of its parts lie on parts there ([param pairs]): a step of
## its -> {the other's step: how many}, for [method _voted].
func _step_votes(was: Array, pairs: Dictionary, twin: Dictionary) -> Dictionary:
	var votes: Dictionary = {}
	for item: Dictionary in was:
		var theirs: int = int(twin[int(pairs[int(item["id"])])]["step"])
		if int(item["step"]) < 0 or theirs < 0:
			continue
		var tally: Dictionary = votes.get(int(item["step"]), {})
		tally[theirs] = int(tally.get(theirs, 0)) + 1
		votes[int(item["step"])] = tally
	return votes


## Which part of [param b] each part of [param a] lies on, laid by [param
## fit] ([method best_match]): id -> id, of those that land on one, the same
## part at the same place filling the same cells, whatever its colour.
func _laid_on(a: Array, b: Array, fit: Dictionary) -> Dictionary:
	var at: Transform3D = fit["at"]
	var by_part: Dictionary = {}
	for item: Dictionary in b:
		if not by_part.has(item["part"]):
			by_part[item["part"]] = []
		(by_part[item["part"]] as Array).append(item)
	var out: Dictionary = {}
	var used: Dictionary = {}
	for item: Dictionary in a:
		var laid: Dictionary = _mirrored(item) if bool(fit["mirrored"]) else item
		var there: Transform3D = at * (laid["at"] as Transform3D)
		for other: Dictionary in by_part.get(laid["part"], []):
			if used.has(other["id"]) \
					or (other["at"] as Transform3D).origin.distance_to(there.origin) > 0.6 \
					or not _same_place(str(laid["part"]), there, other["at"]):
				continue
			out[int(item["id"])] = int(other["id"])
			used[other["id"]] = true
			break
	return out


## Whether any of [param asked] (paths) has a copy, as [method copies_of]
## inside a pass finds them: every path of a part that is no baseplate, read
## from each part's own path, not built into the index; the index's own
## paths where it is made for the model as it is (they are those), not a
## second pass over every part (9 ms on the Titanic).
func _any_copied(asked: Array) -> bool:
	var every: Dictionary = _under if _current() else {}
	if not _current():
		var own: Dictionary = {}
		for brick: BrickWorld.Brick in world.bricks():
			if not scenery.has(brick.id):
				own[path_of(brick)] = true
		_model_walked += world.brick_count()
		for at: String in own:
			var path: String = ""
			for segment: String in segments(at):
				path = join(path, segment)
				every[path] = true
	for path: String in asked:
		var name: String = definition(leaf(path))
		for other: String in every:
			if other == path or within(other, path) or within(path, other):
				continue
			if definition(leaf(other)) == name:
				return true
	return false


## The copies [method copies_follow] would build again for [param
## touched], as [[path, other], ...], without building anything: what
## HiddenColours asks before it keeps a change, so that no copy is rebuilt
## for it. A pair counts when its fit is not exact (a symmetrical assembly
## can fit another copy several ways, and the one the search finds first
## decides).
func unlike_copies(touched: Dictionary) -> Array:
	var paths_touched: Dictionary = {}
	for group: String in touched:
		var path: String = ""
		for segment: String in segments(group):
			path = join(path, segment)
			paths_touched[path] = true
	var out: Array = []
	_begin_pass()
	for path: String in paths_touched:
		var source: Array = content(path)
		if source.is_empty():
			continue
		for other: String in copies_of(path):
			var target: Array = content(other)
			if target.is_empty():
				continue
			var fit: Dictionary = best_match(source, target)
			if not bool(fit["exact"]) and int(fit["score"]) != 0:
				out.append([path, other])
	_end_pass()
	return out


## How a history step moved each brick it moved and changed nothing else
## of: brick id -> where it is now against where it was (now times was's
## inverse). A brick the step names twice, or changes otherwise, is not in it.
func _moved_by(step: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var spoiled: Dictionary = {}
	_gather_moves(step, out, spoiled)
	for brick_id: int in spoiled:
		out.erase(brick_id)
	return out


func _gather_moves(step: Dictionary, out: Dictionary, spoiled: Dictionary) -> void:
	if step.get("undo", "") == "group":
		for inner: Variant in step.get("steps", []):
			_gather_moves(inner, out, spoiled)
		return
	if not step.has("brick"):
		return
	# Which sub-assembly a brick is in changes neither its shape nor its
	# place: a copy made its own and posed in one step (GrabDrag) moved 131
	# parts of 7191's wing alike, and read as spoiled they had a nacelle
	# matched against its copy part by part, 2.1 s in one frame.
	if step.get("undo", "") == "regroup":
		return
	var brick_id: int = builder._live(int(step["brick"]))
	if step.get("undo", "") != "move" or out.has(brick_id):
		spoiled[brick_id] = true
		return
	var brick: BrickWorld.Brick = world.get_brick(brick_id)
	if brick == null:
		spoiled[brick_id] = true
		return
	out[brick_id] = brick.transform * (step["transform"] as Transform3D).affine_inverse()


## Whether every part of the assembly at [param path] moved, and all the same
## way: then it is the shape it was.
func _moved_alike(path: String, moved: Dictionary) -> bool:
	var first: Variant = null
	for brick: BrickWorld.Brick in bricks_under(path):
		var how: Variant = moved.get(brick.id)
		if how == null:
			return false
		if first == null:
			first = how
		elif not Assemblies._alike(how, first):
			return false
	return first != null


## Two moves the same to within what 32-bit transforms keep of them: a
## turn of 7191's wing, read back part by part 300 LDU out, differed in the
## fifth decimal, beyond is_equal_approx, and its nacelle was matched against
## its copy part by part to find nothing to rebuild, 2 s in one frame.
static func _alike(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_to(b.origin) < 0.01 and a.basis.x.distance_to(b.basis.x) < 1e-4 \
		and a.basis.y.distance_to(b.basis.y) < 1e-4 and a.basis.z.distance_to(b.basis.z) < 1e-4


## A pass over many assemblies begins: [method bricks_under] and
## [method paths] answer from one walk of the model, made at the first
## question, until [method _end_pass]. Nested passes share it.
func _begin_pass() -> void:
	if _passing == 0 and not _current():
		_indexed = false
	_passing += 1


func _end_pass() -> void:
	_passing = maxi(0, _passing - 1)
	if _passing == 0 and not _current():
		_under.clear()
		_indexed = false


## Whether the index is made and the model is as it was made for: kept
## into a pass and out of one, as outside one.
func _current() -> bool:
	return _indexed and _indexed_as == _model()


## The bricks under every path, as [method bricks_under] finds them one
## path at a time: each brick under its own path and every path above it.
func _index() -> void:
	var model: Array = _model()
	if _indexed and (_passing > 0 or model == _indexed_as):
		return
	_indexed = true
	_indexed_as = model
	_under.clear()
	# The lists a part goes in (its own path's and each round it) found once
	# a path, not split and joined again a part: the Titanic's 9,205 parts lie
	# in a few hundred paths, and the index is made again after every edit.
	# Each list keeps the model's order, which best_match's ties read.
	var lists_of: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		var own: String = path_of(brick)
		var lists: Variant = lists_of.get(own)
		if lists == null:
			lists = []
			var path: String = ""
			for segment: String in segments(own):
				path = join(path, segment)
				var listed: Variant = _under.get(path)
				if listed == null:
					listed = []
					_under[path] = listed
				(lists as Array).append(listed)
			lists_of[own] = lists
		for listed: Array in lists:
			listed.append(brick)
	_model_walked += world.brick_count()


## The model as the index is kept for: which parts it holds, in their order,
## and their paths (BrickWorld.parts_revision and paths_written), which a part
## lifted, put back, moved or painted changes none of. Each list holds the
## parts themselves, so a part moved or painted is read where it is and as it
## is now. Made again after a lift, the walk and the index of Orthanc's 10,101
## parts were most of the frame that picks a lifted copy again (liftframe), and
## after a paint or a move most of the frame of the next pick (liftframe2).
func _model() -> Array:
	return [world.generation(), world.parts_revision, BrickWorld.paths_written, scenery.size()]


## [method content] of every assembly at once, path -> its content: one
## pass over the model, where asking each path apart is one pass a path.
func contents_by_path() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		_content_into(out, brick)
	return out


## [param brick] in [param out] under its own path and every path above it,
## as [method contents_by_path] has it, scenery left out; and each of those
## paths in [param paths], scenery's too, as [method paths] lists them.
func _content_into(out: Dictionary, brick: BrickWorld.Brick, paths: Variant = null) -> void:
	var own: String = path_of(brick)
	var path: String = ""
	var skip: bool = scenery.has(brick.id)
	for segment: String in segments(own):
		path = join(path, segment)
		if paths != null:
			(paths as Dictionary)[path] = true
		if skip:
			continue
		if not out.has(path):
			out[path] = []
		(out[path] as Array).append({"part": brick.part_id, "color": brick.color_code,
			"at": brick.transform, "rest": own.substr(path.length()).trim_prefix("/"),
			"id": brick.id, "step": brick.step})


## Whether ``a`` lies exactly on ``b``, as [method best_match] says it, but
## asking only that: the same parts in the same colours first, and each way
## of laying one on the other given up at its first part that lands on
## nothing. {"at", "mirrored", "exact", "bases"}: "bases" when each part
## then lies turned as it is, not only filling the cells it fills.
##
## Of a fit laid as it is and a mirrored one, the one laying each part
## turned as it is: a mirrored copy of parts that look the same turned a
## half (twice_mirror's wing, a plate and a tile) lies on the first copy
## turned a half too, filling the same cells, and was written so, by a
## matrix that turns. Opened again, each of its parts came back turned a
## half from where the model had it (kt5check F2): a part read through a
## reflecting matrix is put down in its reflection (unmirror), and only the
## mirror lays each part back as it was.
func exact_match(a: Array, b: Array) -> Dictionary:
	var none: Dictionary = {"at": Transform3D.IDENTITY, "mirrored": false, "score": 0,
		"exact": false, "bases": false}
	if a.is_empty() or a.size() != b.size():
		return none
	# Other colours: neither as it is nor mirrored (a mirror never recolours a
	# part) is each part on one in its colour, and it was mirrored to find so,
	# each of its shapes weighed by Mirror the first time ([method
	# best_match]). The one caller reads a fit only when it is exact.
	if not _same_colours(a, b):
		return none
	var tally: Dictionary = {}
	for item: Dictionary in a:
		var key: String = "%s|%d" % [item["part"], int(item["color"])]
		tally[key] = int(tally.get(key, 0)) + 1
	for item: Dictionary in b:
		var key: String = "%s|%d" % [item["part"], int(item["color"])]
		if int(tally.get(key, 0)) <= 0:
			# A part reflected may be its other hand: only a mirror can match.
			return _exact_mirrored(a, b)
		tally[key] = int(tally[key]) - 1
	var found: Dictionary = _rigid_match(a, b, true)
	found["mirrored"] = false
	if bool(found["exact"]) and bool(found["bases"]):
		return found
	var mirrored: Dictionary = _exact_mirrored(a, b)
	if bool(mirrored["exact"]) and (bool(mirrored["bases"]) or not bool(found["exact"])):
		return mirrored
	return found if bool(found["exact"]) else mirrored


func _exact_mirrored(a: Array, b: Array) -> Dictionary:
	var wanted: int = (_wanted as Array).size() if _trying() else 0
	var from: Array = a.map(func(item: Dictionary) -> Dictionary: return _mirrored(item))
	# Tried with parts not mirrored yet (frames_paced): no fit, and none of
	# the covers of parts laid where no mirror puts them wanted.
	if _trying() and (_wanted as Array).size() > wanted:
		return {"at": Transform3D.IDENTITY, "score": 0, "exact": false, "colours": false,
			"bases": false, "mirrored": true}
	var found: Dictionary = _rigid_match(from, b, true)
	found["mirrored"] = true
	return found


## The parts of an assembly and everything inside it: part, colour, where,
## and the group below the assembly ("" for its own parts).
func content(path: String) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in bricks_under(path):
		out.append({"part": brick.part_id, "color": brick.color_code,
			"at": brick.transform, "rest": path_of(brick).substr(path.length()).trim_prefix("/"),
			"id": brick.id, "step": brick.step, "origin": brick.origin})
	return out


## The step of a copy built in the steps of the one round it that most of
## the parts of [param step] of the copy it follows lie on ([param votes],
## Assemblies._step_votes), or of its nearest step that any lie on; [param
## step] itself when none do: where a part put down in one goes in the other.
static func _voted(votes: Dictionary, step: int) -> int:
	var nearest: int = -1
	for one: int in votes:
		if nearest < 0 or absi(one - step) < absi(nearest - step) \
				or absi(one - step) == absi(nearest - step) and one < nearest:
			nearest = one
	if nearest < 0:
		return step
	var tally: Dictionary = votes[nearest]
	var best: int = -1
	for to: int in tally:
		if best < 0 or int(tally[to]) > int(tally[best]) \
				or int(tally[to]) == int(tally[best]) and to < best:
			best = to
	return best


## A part reflected across the world's x = 0 plane, as Mirror reflects one:
## put where its reflection is, turned to look reflected, its other hand
## where it has one.
func _mirrored(item: Dictionary) -> Dictionary:
	# Tried (frames_paced): a part not looked at yet is looked at first, in
	# a slice of its own.
	if _trying() and not _imaged.has(item["part"]):
		(_wanted as Array).append(str(item["part"]))
		return item
	var image: Dictionary = Later.script(&"Mirror").image(library, item["part"], item["at"], 0, 0.0)
	return {"part": image["part"], "color": item["color"], "at": image["at"]}


## How ``a`` lies on ``b``: the turn and shift, mirrored or not, that lays
## the most of a's parts on b's. {"at", "mirrored", "score", "exact"};
## exact when every part of each lies on one of the other, in its colour.
func best_match(a: Array, b: Array) -> Dictionary:
	var best: Dictionary = {"at": Transform3D.IDENTITY, "mirrored": false, "score": 0,
		"exact": false, "bases": false}
	for mirrored: bool in [false, true]:
		# Laid exactly as it is, each part turned as it is, a mirrored fit
		# could only tie, and a tie does not replace it.
		if mirrored and bool(best["exact"]) and bool(best["bases"]):
			break
		# Every part laid as it is, each turned as it is, but not exactly: a
		# mirrored fit lays no more and none turned more as it is, so it
		# replaces this one only laid exactly, every part in its colour on
		# one of b's, one for one. A mirror moves and turns parts and never
		# recolours one, so where a and b hold other colours it cannot. A
		# paint in one copy so tried the copy mirrored, and Mirror weighed
		# each of its shapes for the first time: on Orthanc, 209 ms of the
		# lift after it, 19 shapes (reds376, mirrorwarm).
		if mirrored and int(best["score"]) == a.size() and bool(best["bases"]) \
				and not _same_colours(a, b):
			break
		var from: Array = a.map(func(item: Dictionary) -> Dictionary:
			return _mirrored(item)) if mirrored else a
		var found: Dictionary = _rigid_match(from, b)
		# As many laid either way: the exact one, then the one laying each
		# part turned as it is (exact_match). A mirrored copy of parts that
		# look the same turned a half was taken for one turned, and a part
		# added to the first copy went into it turned, not in its other hand.
		var tie: bool = int(found["score"]) == int(best["score"])
		if int(found["score"]) > int(best["score"]) or tie and (
				(bool(found["exact"]) and not bool(best["exact"]))
				or (bool(found["exact"]) == bool(best["exact"])
					and bool(found["bases"]) and not bool(best["bases"]))):
			best = found
			best["mirrored"] = mirrored
	return best


## Whether [param a] and [param b] hold as many parts of each colour: what
## any fit laying each part of one exactly on a part of the other needs,
## mirrored or not.
static func _same_colours(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	var tally: Dictionary = {}
	for item: Dictionary in a:
		var colour: int = int(item["color"])
		tally[colour] = int(tally.get(colour, 0)) + 1
	for item: Dictionary in b:
		var colour: int = int(item["color"])
		var left: int = int(tally.get(colour, 0))
		if left <= 0:
			return false
		tally[colour] = left - 1
	return true


func _rigid_match(a: Array, b: Array, exact_only: bool = false) -> Dictionary:
	var best: Dictionary = {"at": Transform3D.IDENTITY, "score": 0, "exact": false,
		"colours": false, "bases": false}
	if a.is_empty() or b.is_empty():
		return best
	# b by part, for the candidates and the look-ups.
	var by_part: Dictionary = {}
	for item: Dictionary in b:
		var part: String = item["part"]
		if not by_part.has(part):
			by_part[part] = []
		(by_part[part] as Array).append(item)
	# A few anchors of a, rarest in b first: each laid on each b of its part
	# (and turned a half on it, for a part that looks the same either way)
	# is a candidate.
	var anchors: Array = a.duplicate()
	anchors.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return (by_part.get(x["part"], []) as Array).size() \
			< (by_part.get(y["part"], []) as Array).size())
	# Exactly: Basis(Vector3.UP, PI) is sin(PI) off square, 9e-8, and a copy
	# laid on its first by it was written so, beside a first mirrored back
	# whose parts stand turned a half on themselves: "1 16 0 0 300 1 0
	# -0.00000009 0 1 0 0.00000009 0 1" for a line nobody touched (mirrorfix,
	# mirrorreview F3).
	var half := Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1)), Vector3.ZERO)
	var tried: int = 0
	# Every part laid in its colour, some only filling the cells their
	# match fills: only a way laying each turned as it is can do better,
	# and only that is looked for after it, given up at a part that does
	# not lie so (cheap: no part's cells are asked for).
	var laid: bool = false
	for anchor: Dictionary in anchors.slice(0, 3):
		var mates: Array = by_part.get(anchor["part"], [])
		for mate: Dictionary in mates:
			for spin: Transform3D in [Transform3D.IDENTITY, half]:
				# As the anchor lies on its mate, never made square: a file's
				# turns are rounded (10030's 0.951/0.308), so two copies the
				# file placed by them lie on each other by a turn a hair off
				# square. Made square, it laid a copy's far parts up to 0.44
				# LDU off, no part turned as it is, so a mirror image or a
				# half turn of pins that look alike was taken for it, and 27
				# of 10030's copies were written as sub-models of their own at
				# a whole write (exactsave).
				var at: Transform3D = (mate["at"] as Transform3D) * spin \
					* (anchor["at"] as Transform3D).affine_inverse()
				var scored: Dictionary = _score(at, a, by_part, exact_only or laid, laid)
				tried += 1
				if laid:
					if int(scored["score"]) == a.size() and bool(scored["colours"]):
						best = scored
						best["at"] = at
						best["exact"] = a.size() == b.size()
						return best
					continue
				if int(scored["score"]) > int(best["score"]) or (
						int(scored["score"]) == int(best["score"])
						and ((bool(scored["colours"]) and not bool(best["colours"]))
							or (bool(scored["colours"]) == bool(best["colours"])
								and bool(scored["bases"]) and not bool(best["bases"])))):
					best = scored
					best["at"] = at
				# Every part laid, in its colour, each turned as it is: nothing
				# can lay more, and a tie never replaces it, so the rest of the
				# search would end with this one. It went on through every
				# anchor's every mate, 400 tries, for each of a model's copies.
				if int(best["score"]) == a.size() and bool(best["colours"]):
					best["exact"] = a.size() == b.size()
					if bool(best["bases"]):
						return best
					laid = true
			if tried > 400:
				break
	if laid:
		return best
	best["exact"] = int(best["score"]) == a.size() and a.size() == b.size() \
		and bool(best["colours"])
	return best


## How many of a's parts, laid by ``at``, land on a part of b: the same
## part, at the same place, filling the same cells. {"score", "colours":
## each in its colour, "bases": each turned as the one it lands on}; with
## [param turned_alike], a part lands only on one turned as it is.
func _score(at: Transform3D, a: Array, by_part: Dictionary,
		exact_only: bool = false, turned_alike: bool = false) -> Dictionary:
	var score: int = 0
	var colours: bool = true
	var bases: bool = true
	var used: Dictionary = {}
	for item: Dictionary in a:
		var to: Transform3D = at * (item["at"] as Transform3D)
		var hit: Dictionary = {}
		var alike: bool = false
		for other: Dictionary in by_part.get(item["part"], []):
			if used.has(other["id"]):
				continue
			if (other["at"] as Transform3D).origin.distance_to(to.origin) > 0.6:
				continue
			if (other["at"] as Transform3D).basis.is_equal_approx(to.basis):
				hit = other
				alike = true
				break
			# Filling the same cells turned otherwise: taken where none
			# there is turned as it is.
			if hit.is_empty() and not turned_alike \
					and _same_place(str(item["part"]), to, other["at"]):
				hit = other
		if hit.is_empty():
			# Asked only whether it lies exactly: it does not.
			if exact_only:
				return {"score": score, "colours": false, "bases": false}
			continue
		used[hit["id"]] = true
		score += 1
		bases = bases and alike
		if int(hit["color"]) != int(item["color"]):
			colours = false
	return {"score": score, "colours": colours, "bases": bases and score > 0}


## Which part of the copy at [param to] each part of the copy at [param
## from] is, brick id -> brick id, by how one lies on the other
## ([method best_match]). Empty unless they match exactly, part for part
## and colour for colour: what HiddenColours reads to keep copies alike.
func counterparts(from: String, to: String) -> Dictionary:
	var a: Array = content(from)
	var b: Array = content(to)
	var fit: Dictionary = best_match(a, b)
	if not bool(fit["exact"]):
		return {}
	var at: Transform3D = fit["at"]
	var by_part: Dictionary = {}
	for item: Dictionary in b:
		if not by_part.has(item["part"]):
			by_part[item["part"]] = []
		(by_part[item["part"]] as Array).append(item)
	var out: Dictionary = {}
	var used: Dictionary = {}
	for item: Dictionary in a:
		var laid: Dictionary = _mirrored(item) if bool(fit["mirrored"]) else item
		var there: Transform3D = at * (laid["at"] as Transform3D)
		for other: Dictionary in by_part.get(laid["part"], []):
			if used.has(other["id"]) \
					or (other["at"] as Transform3D).origin.distance_to(there.origin) > 0.6 \
					or not _same_place(str(laid["part"]), there, other["at"]):
				continue
			out[int(item["id"])] = int(other["id"])
			used[other["id"]] = true
			break
	return out if out.size() == a.size() else {}


func _same_place(part: String, here: Transform3D, there: Transform3D) -> bool:
	if here.basis.is_equal_approx(there.basis):
		return true
	var mesh: Lbm.PartMesh = library.mesh_for(part)
	if mesh == null:
		return false
	# Tried (frames_paced): a cover not kept yet is worked out first, in a
	# slice of its own.
	if _trying():
		var before: int = (_wanted as Array).size()
		for basis: Basis in [here.basis, there.basis]:
			if builder.cover_wanted(mesh, basis):
				(_wanted as Array).append([mesh, basis])
		if (_wanted as Array).size() > before:
			return false
	# A part that looks the same turned: the same cells filled.
	return builder.boxes_for(mesh, here) == builder.boxes_for(mesh, there)


# -- files --------------------------------------------------------------------


## Paths in the order a file lists them: outermost first, then by name,
## the first copy before the second.
static func in_file_order(found: Array) -> Array:
	var out: Array = found.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool:
		var depth_a: int = a.count("/")
		var depth_b: int = b.count("/")
		if depth_a != depth_b:
			return depth_a < depth_b
		return a.naturalnocasecmp_to(b) < 0)
	return out


## Every assembly's frame and definition, for LdrModel.write_tree: the first
## copy of each definition is written in its frame ([method _first_frame]:
## a sub-model the file had in the frame the file gave it, one the app made
## at the file's origin, a minifigure in the frame [param figures] gives
## it), and each other copy is placed by
## how it lies on that one — mirrored, by a reflecting matrix. A copy that
## no longer lies exactly on the first is written as a definition of its
## own rather than lose what makes it different, and a copy that lies on
## such a one is a copy of it.
##
## Each copy's content read in one pass over the model, and each copy only
## asked whether it lies exactly on the first ([method exact_match]): saving
## 42043-1 (7,909 parts, sub-models five deep) took 718 s, nearly all of it
## here, scanning every part for each copy and scoring up to 400 ways one
## copy might lie on another that could not lie on it at all.
##
## A copy is what it holds: its parts on the baseplate, and those the model
## has that are not ([param held]: [path, part, colour] each, ModelStore's
## on their way and those the catalogue lacks, by the copy they are in now,
## BrickWorld.held_path). A copy holding any of those the first does not is
## a definition of its own too, so each is written with what it holds. Which
## of them, not where: they keep their place as the file had it while their
## copy moves (awaited_at), and a moved copy is still the same sub-model.
## Up to 2026-11-12 its parts alone were compared, and the definition went
## out from the first copy only: a copy pasted beside one holding a part the
## catalogue lacks came first, and that part was in no file (pc2check A2, H).
## A copy holding fewer of them than the first is the first's, as live writes
## it: one goes out of a copy only with the copy (ModelStore._held_go_with),
## so a copy without it is one a change put down without bringing it, and
## the first's definition gives it back. Made a definition of its own, each
## of three copies a Pattern laid was a sub-model without the sub-model's
## lights and views, three on the next open (pc3check KP).
##
## A copy placed in another colour is a copy: each part in the colour the
## first's is in, or in the colour this copy is placed in where the first's
## is in the colour that one is placed in. LDraw places a sub-model by a
## line "1 <colour>" that hands its colour to the definition's parts of
## colour 16, so a red tower and a blue one are one sub-model, its red parts
## written in 16 (each copy's "colour": the colour its reference hands them,
## where its definition's copies are placed in two). Compared colour for
## colour, the blue tower went out as a definition of its own, "Tower 2",
## after every whole write (copyfaults3).
##
## And a copy is the copies inside it: each where the first's is, written as
## the same definition, in the colour its reference then gives it. A car
## whose wing was taken apart is no copy of one whose wing stands, though
## each part of the one lies on a part of the other: written as one, the
## second car's wing was in no sub-model the file placed, and gone at the
## next open (lp2check N2). So the copies inside a copy are settled first
## ([method _written_as]).
##
## Each definition is written from the copy its others were laid on, marked
## "master" (LdrModel.write_tree writes its section from that one): which of
## its parts are written in 16 is read from that copy's colours. Written
## from the outermost copy instead, a blue wing laid on a red car's, its
## fixed blue tile went out in 16, and both cars' tiles came back red
## (cf3check O2). [param units] is each copy's step as the save writes it
## (BrickWorld.unit_steps' form, the world's own where null): a copy built
## in the steps of the one round it has no section of its own, its parts
## written by their colours in that one's, so no copy laid on it, and none
## round it, is placed in a colour of its own. Read from the world's steps
## while the save wrote the plan's, a truck in another colour wrote its
## wheels' yellow parts red (cf3check, 8143-1).
func file_frames(figures: Dictionary = {}, held: Array = [], units: Variant = null) -> Dictionary:
	var ctx: Dictionary = _frames_ctx(contents_by_path(), paths(), figures, held, units)
	while true:
		_frames_pass(ctx)
		if _settled(ctx):
			break
	return ctx["out"]


func _frames_ctx(contents: Dictionary, all_paths: PackedStringArray, figures: Dictionary,
		held: Array, units: Variant, read: Variant = null) -> Dictionary:
	return {"contents": contents, "holding": held_by_path(held), "figures": figures,
		"ordered": in_file_order(Array(all_paths)), "own": {},
		"units": world.unit_steps if units == null else units,
		"origin": Transform3D(Basis.IDENTITY, lift.call()),
		"read": _read_frames() if read == null else read}


## Whether [param ctx]'s pass is the last. A copy laid on another before the
## colour its inner copies are placed in was settled is written as a
## definition of its own where that colour, settled, has the first's
## reference place one of them otherwise: then another pass.
func _settled(ctx: Dictionary) -> bool:
	var wrong: Array = _placed_otherwise(ctx)
	for path: String in wrong:
		(ctx["own"] as Dictionary)[path] = true
	return wrong.is_empty()


## [method file_frames] of the model as it stands, as Find and Replace and Use
## what I own read them (no figures, nothing held, the world's own steps),
## kept until the model or its steps change: Find and Replace looked them up
## again at each word typed, 0.2 to 0.96 s a time on 10179 (osfix).
func frames_now() -> Dictionary:
	if not frames_current():
		_frames_kept = [_frames_key(), file_frames()]
	return _frames_kept[1]


## Whether [method frames_now] has them for the model as it stands.
func frames_current() -> bool:
	return _frames_kept.size() == 2 and _frames_kept[0] == _frames_key()


## [method frames_now], worked out a slice of a frame at a time (FramePace),
## so no frame of it is long: on 10179 it was one frame of 0.96 s, a copy of
## four parts 159 ms of it while its shapes were read. Work that takes more
## than a slice says so in the status bar ([param words]). A model changed
## while it goes on is begun again; the same frames as [method file_frames].
##
## A copy's first fit is tried before it is written ([member _wanted]): its
## first looks at shapes, each cover of a part tilted as it lies and each
## part's mirror image, were up to 440 ms of one frame for a copy of four
## parts on 10179, its tilted parts' covers worked out for each way it might
## lie. Each look a try wants is worked out on its own, a slice at a time,
## and the copy tried again, until a try wants none: that try, the same code
## reading only what is kept, is the copy written.
func frames_paced(words: String) -> Dictionary:
	var pace := FramePace.new()
	var job: Working.Job = null
	_imaged = {}
	# A mirrored copy's first look reads Mirror's index of handed parts:
	# made here first, a slice at a time, not in that copy's frame.
	var mirror: GDScript = Later.script(&"Mirror")
	if not frames_current() and not mirror.indexed(library):
		job = _say_paced(job, words)
		await mirror.index_paced(library, pace)
	while not frames_current():
		var key: Array = _frames_key()
		var contents: Dictionary = {}
		var found: Dictionary = {}
		var ctx: Dictionary = {}
		var settled: bool = false
		# Where the file framed each copy, a part at a time with the rest.
		var locals: Dictionary = world.kept_lines.get("locals", {})
		var votes: Dictionary = _votes(locals)
		for brick: BrickWorld.Brick in world.bricks():
			_content_into(contents, brick, found)
			if not locals.is_empty():
				_read_vote(votes, brick, locals)
			if pace.due():
				job = _say_paced(job, words)
				await pace.next()
				if _frames_key() != key:
					break
		if _frames_key() == key:
			var listed := PackedStringArray(found.keys())
			listed.sort()
			ctx = _frames_ctx(contents, listed, {}, [], null, _read_said(votes))
		while not ctx.is_empty() and not settled and _frames_key() == key:
			_pass_begin(ctx)
			for path: String in ctx["ordered"]:
				while not (ctx["out"] as Dictionary).has(path) and _frames_key() == key:
					var tried: Dictionary = _trial(ctx)
					_wanted = []
					_written_as(path, tried)
					var wanted: Array = _wanted
					_wanted = null
					if wanted.is_empty():
						ctx.merge(tried, true)
						break
					for look: Variant in wanted:
						_look(look)
						if pace.due():
							job = _say_paced(job, words)
							await pace.next()
							if _frames_key() != key:
								break
				if _frames_key() != key:
					break
				if pace.due():
					job = _say_paced(job, words)
					await pace.next()
					if _frames_key() != key:
						break
			if _frames_key() == key:
				_pass_end(ctx)
				settled = _settled(ctx)
		if settled and _frames_key() == key:
			_frames_kept = [key, ctx["out"]]
	if job != null:
		# Spread over frames: what is done with them (Find and Replace's find
		# over every copy) has a frame of its own, not the rest of this one's
		# last slice. In one with it, 10179's was 93 to 99 ms.
		await pace.next()
		job.end()
	return _frames_kept[1]


static func _say_paced(job: Working.Job, words: String) -> Working.Job:
	return job if job != null else Working.begin(words)


## While [method frames_paced] tries a copy's fit: the first looks at shapes
## the try wants, each taken in a slice of its own ([method _look]): [a
## PartMesh, a Basis] for a cover not kept yet, a part id for a part Mirror
## has not looked at this time. The try answers as though each were not
## there, and is dropped. Null at all other times; asked only on the main
## thread, so a fit on a worker never sees it.
var _wanted: Variant = null
## The parts [method frames_paced] has had Mirror look at this time.
var _imaged: Dictionary = {}


func _trying() -> bool:
	return OS.get_thread_caller_id() == OS.get_main_thread_id() and _wanted != null


## One look [member _wanted] asked for, taken: the cover worked out and kept,
## or the part mirrored once, its shape and its other hand's weighed.
func _look(look: Variant) -> void:
	if look is String:
		if not _imaged.has(look):
			_mirrored({"part": look, "color": 0, "at": Transform3D.IDENTITY})
			_imaged[look] = true
	elif builder.cover_wanted(look[0], look[1]):
		builder.boxes_for(look[0], Transform3D(look[1], Vector3.ZERO))


## [param ctx] with what [method _written_as] writes copied, to try a copy
## on and drop or keep.
static func _trial(ctx: Dictionary) -> Dictionary:
	var out: Dictionary = ctx.duplicate()
	for key: String in ["out", "masters", "taken", "hands", "laid"]:
		out[key] = (ctx[key] as Dictionary).duplicate(key == "masters")
	return out


## [method frames_now]'s: [the model and its steps as they were worked out
## for, the frames].
var _frames_kept: Array = []


## The frames read where each part stands and what colour it is (best_match),
## so they look again at every change of the model (model_revision), not only
## at one of the tree's parts ([method _model]).
func _frames_key() -> Array:
	return _model() + [world.model_revision, world.unit_steps.hash(), lift.call()]


## One pass of [method file_frames] over [param ctx]'s copies, each but
## those in its "own" laid on the copies written before it.
func _frames_pass(ctx: Dictionary) -> void:
	_pass_begin(ctx)
	for path: String in ctx["ordered"]:
		_written_as(path, ctx)
	_pass_end(ctx)


func _pass_begin(ctx: Dictionary) -> void:
	var out: Dictionary = {}
	## Each definition -> the copies written as definitions of it: its first,
	## then each that went its own way.
	var masters: Dictionary = {}
	var taken: Dictionary = {}
	ctx["out"] = out
	ctx["masters"] = masters
	ctx["taken"] = taken
	## A definition written -> the colour its first copy hands its parts of
	## colour 16, where its copies are placed in two.
	ctx["hands"] = {}
	## A copy laid on another -> [how it lies on its colours (_copy_fit's
	## "swap"), each copy inside the other its section places -> this one's].
	ctx["laid"] = {}
	# Each definition's first copy the file framed, where its first is none
	# (made here, or one the file had built in another's steps and written
	# after IN lines): its others laid on that one, the file's frame is kept.
	# Laid on the first, a copy pasted beside two written after IN lines,
	# whose section was the file's, was written in the file's origin's frame.
	var read: Dictionary = ctx.get("read", {})
	var framed: Dictionary = {}      ## def -> its first copy the file framed
	for path: String in ctx["ordered"]:
		var def: String = definition(leaf(path))
		if not framed.has(def) and read.get(path) is Transform3D:
			framed[def] = path
	for path: String in ctx["ordered"]:
		var def: String = definition(leaf(path))
		taken[def] = true
		if not masters.has(def) and str(framed.get(def, path)) == path:
			masters[def] = [path]
			out[path] = {"frame": _first_frame(ctx, path), "def": def}


func _pass_end(ctx: Dictionary) -> void:
	var out: Dictionary = ctx["out"]
	var masters: Dictionary = ctx["masters"]
	var hands: Dictionary = ctx["hands"]
	for path: String in out:
		var entry: Dictionary = out[path]
		if hands.has(entry["def"]) and not entry.has("colour"):
			entry["colour"] = int(hands[entry["def"]])
	# Each written definition's first: the one its copies were laid on.
	for def: String in masters:
		for master: String in masters[def]:
			(out[master] as Dictionary)["master"] = true


## How the copy at [param path] is written, into [param ctx]'s "out": as a
## copy of the first of its definition, or of one written as a definition of
## its own, that it lies on ([method _copy_fit]); else as one of its own.
func _written_as(path: String, ctx: Dictionary) -> void:
	var out: Dictionary = ctx["out"]
	if out.has(path):
		return
	var def: String = definition(leaf(path))
	var masters: Dictionary = ctx["masters"]
	if not (ctx["own"] as Dictionary).has(path):
		for master: String in (masters[def] as Array).duplicate():
			var fit: Dictionary = _copy_fit(master, path, ctx)
			if not bool(fit["exact"]):
				continue
			var reflect: Transform3D = LdrModel.REFLECT_X if bool(fit["mirrored"]) \
				else Transform3D.IDENTITY
			var written: String = (out[master] as Dictionary)["def"]
			# The frame the file gave it where it lies there (_read_fit); else
			# laid on the first as its parts lie (_rigid_match). Fitted
			# square, 38 of 10030's parts came back up to 0.44 LDU off at a
			# whole write, 6 pins and plates turned a half (exactsave).
			out[path] = {"frame": fit["frame"] if fit.has("frame") else (fit["at"] as Transform3D)
				* reflect * ((out[master] as Dictionary)["frame"] as Transform3D), "def": written}
			# And which copy inside it is which inside the first: its line
			# says their numbers (LdrModel.COPY_META), the section's being the
			# first's (cf3check O1).
			if not (fit.get("copies", {}) as Dictionary).is_empty():
				(out[path] as Dictionary)["copies"] = fit["copies"]
			var swap: Vector2i = fit["swap"]
			if swap.x >= 0:
				(ctx["hands"] as Dictionary)[written] = swap.x
				(out[path] as Dictionary)["colour"] = swap.y
			(ctx["laid"] as Dictionary)[path] = [swap, fit["inner"]]
			return
	# Its number, or the next of its definition free across the whole model:
	# every copy, held ones too, and every name given (LdrModel.own_name).
	var taken: Dictionary = ctx["taken"]
	var own: String = LdrModel.own_name(def, copy_of(leaf(path)), taken,
		(ctx["ordered"] as Array) + (ctx["holding"] as Dictionary).keys())
	taken[own] = true
	(masters[def] as Array).append(path)
	out[path] = {"frame": _first_frame(ctx, path), "def": own}


## Whether the copy at [param path] lies on [param master], a copy written
## as a definition, as [method file_frames] counts a copy: {"exact", "at",
## "mirrored", "swap": Vector2i(the colour [param master] hands its parts of
## 16, the one this copy hands them) where they differ, else (-1, -1),
## "inner": each copy inside [param master] its own section places -> the
## one inside this copy it lies on, and "copies": the same of every copy
## inside it, at any depth, by its path within each}.
func _copy_fit(master: String, path: String, ctx: Dictionary) -> Dictionary:
	var none: Dictionary = {"exact": false}
	var contents: Dictionary = ctx["contents"]
	var a: Array = contents.get(master, [])
	var b: Array = contents.get(path, [])
	if a.is_empty() or a.size() != b.size():
		return none
	var out: Dictionary = ctx["out"]
	var units: Dictionary = ctx["units"]
	var swap: Vector2i = _colour_swap(a, b,
		int((ctx["hands"] as Dictionary).get((out[master] as Dictionary)["def"], -1)))
	if swap.x == -2:
		return none
	# A copy built in the steps of the one round it has no reference to say a
	# colour by: its parts go out in theirs.
	if swap.x >= 0 and (AuthorSteps.in_parent(world, master, units)
			or AuthorSteps.in_parent(world, path, units)):
		return none
	# What it holds that is not shown, as the first's are written: each of
	# those in the colour the first is placed in in 16, so in this copy's
	# (cf3check H1, H3: a part held in fixed red written in 16 came back blue).
	var holding: Dictionary = ctx["holding"]
	if not _holds_within(holding.get(path, {}), _held_handed(holding.get(master, {}), swap)):
		return none
	var laid_a: Array = _recoloured(a, swap)
	var laid_b: Array = _recoloured(b, swap)
	# Where the file framed it, it lies there: the matrix the file read, not
	# one fitted to its parts ([method _read_fit]).
	var fit: Dictionary = _read_fit(laid_a, laid_b, (ctx.get("read", {}) as Dictionary).get(path),
		(out[master] as Dictionary)["frame"])
	if fit.is_empty():
		fit = exact_match(laid_a, laid_b)
	if not bool(fit["exact"]):
		return none
	fit["swap"] = swap
	fit["inner"] = {}
	var nested: bool = a.any(func(item: Dictionary) -> bool: return not str(item["rest"]).is_empty()) \
		or b.any(func(item: Dictionary) -> bool: return not str(item["rest"]).is_empty())
	var mirrored: bool = bool(fit["mirrored"])
	if swap.x < 0 and not nested and not mirrored:
		return fit
	# Placed by a mirror, each part comes back where the reflection of the
	# first's puts it: only where that is where it is. Within the tolerance
	# a copy is matched by, 10256-1's headlight bricks and arches came back
	# half an LDU from where they stood (cf3check).
	var pairs: Array = fit["pairs"] if fit.has("pairs") \
		else _laid_pairs(laid_a, laid_b, fit, MIRROR_NEAR if mirrored else 0.6)
	if pairs.is_empty():
		return none
	# Each copy inside the one where the other's is, one for one, and each
	# part in its colour or, in the section of its own, in this copy's.
	var inner: Dictionary = {}
	var back: Dictionary = {}
	for pair: Array in pairs:
		var one: Dictionary = pair[0]
		var two: Dictionary = pair[1]
		var below_a: PackedStringArray = segments(str(one["rest"]))
		var below_b: PackedStringArray = segments(str(two["rest"]))
		if below_a.size() != below_b.size():
			return none
		var in_a: String = ""
		var in_b: String = ""
		var home: bool = true
		for n: int in below_a.size():
			in_a = join(in_a, below_a[n])
			in_b = join(in_b, below_b[n])
			if str(inner.get(in_a, in_b)) != in_b or str(back.get(in_b, in_a)) != in_a:
				return none
			inner[in_a] = in_b
			back[in_b] = in_a
			home = home and AuthorSteps.in_parent(world, join(master, in_a), units)
		if home and int(two.get("shown", two["color"])) \
				!= _handed(int(one.get("shown", one["color"])), swap):
			return none
	# Each copy inside written as the same definition; one the section of
	# either places, placed in the colour this copy's reference gives it.
	# One built in the steps of the one round it is written in that one's
	# section, its parts by their colours: no copy round it is placed in a
	# colour of its own.
	var placed: Dictionary = {}
	for in_a: String in inner:
		var whole_a: String = join(master, in_a)
		var whole_b: String = join(path, str(inner[in_a]))
		if swap.x >= 0 and (AuthorSteps.in_parent(world, whole_a, units)
				or AuthorSteps.in_parent(world, whole_b, units)):
			return none
		_written_as(whole_a, ctx)
		_written_as(whole_b, ctx)
		if str((out[whole_a] as Dictionary)["def"]) != str((out[whole_b] as Dictionary)["def"]):
			return none
		if not _placed_from(master, in_a, units):
			continue
		placed[whole_a] = whole_b
		if _hands_of(whole_b, ctx) != _handed(_hands_of(whole_a, ctx), swap):
			return none
	fit["inner"] = placed
	fit["copies"] = inner
	return fit


## How the copy whose parts are [param b] lies on the copy written as a
## definition whose parts are [param a] (written in [param master_frame]),
## where the file framed it at [param read] ([method _read_frames]): by that
## frame exactly, mirrored only where the file's matrix mirrors against the
## first's, each part of [param a] there on one of [param b] in its colour
## and turned as it is (within a five-hundredth: the frames are the file's
## rounded numbers, read and multiplied). {"exact", "at", "mirrored",
## "bases", "frame": [param read], "pairs": [method _laid_pairs]'s}, or {}
## where it has no such frame or does not lie there: then it is fitted
## ([method exact_match]). Fitted, a copy of a pin whose two ends look alike
## lay on the first turned a half, and one of pins and plates in its mirror
## image, where the file had neither (10030-1's subModel-39 and 40).
func _read_fit(a: Array, b: Array, read: Variant, master_frame: Transform3D) -> Dictionary:
	if not (read is Transform3D):
		return {}
	var frame: Transform3D = read
	var mirrored: bool = frame.basis.determinant() * master_frame.basis.determinant() < 0.0
	var reflect: Transform3D = LdrModel.REFLECT_X if mirrored else Transform3D.IDENTITY
	var at: Transform3D = frame * master_frame.affine_inverse() * reflect
	var by_part: Dictionary = {}
	for item: Dictionary in b:
		if not by_part.has(item["part"]):
			by_part[item["part"]] = []
		(by_part[item["part"]] as Array).append(item)
	var used: Dictionary = {}
	var pairs: Array = []
	var alike: bool = true
	for item: Dictionary in a:
		var laid: Dictionary = _mirrored(item) if mirrored else item
		var there: Transform3D = at * (laid["at"] as Transform3D)
		var hit: Dictionary = {}
		var hit_alike: bool = false
		for other: Dictionary in by_part.get(laid["part"], []):
			if used.has(other["id"]) or int(other["color"]) != int(item["color"]) \
					or (other["at"] as Transform3D).origin.distance_to(there.origin) > MIRROR_NEAR:
				continue
			if _turned_alike((other["at"] as Transform3D).basis, there.basis):
				hit = other
				hit_alike = true
				break
			# Or laid as it is, their lines alike ([method _lined]): a copy a
			# Mirror took back to its others' hand stands as the Mirror's image
			# of its reflection, a plate on the plane turned a half on itself,
			# and is written by its lines (as_lined). Fitted to where its parts
			# stand instead, a copy of a wing whose every part is on its plane
			# lay on it turned a half, and the line placing it, which nobody
			# touched, was written turned (mirrorfix).
			if not mirrored and _lined_alike(item, other, at):
				hit = other
				hit_alike = true
				break
			# A mirrored part is its reflection's image (Mirror.image), which
			# may be the part turned to fill the same cells.
			if hit.is_empty() and mirrored and _same_place(str(laid["part"]), there, other["at"]):
				hit = other
		if hit.is_empty():
			return {}
		alike = alike and hit_alike
		used[hit["id"]] = true
		pairs.append([item, hit])
	return {"exact": true, "at": at, "mirrored": mirrored, "bases": alike, "score": a.size(),
		"frame": frame, "pairs": pairs}


## Whether two turns are one but for a file's rounding, read and multiplied:
## each element within a five-hundredth. A part turned a half or a quarter
## on itself is a whole 1 or 2 off in some element.
## Whether [param a], a part of the copy written as a definition, laid by
## [param at] on [param b], a part of another copy, is where b is turned as
## b is, where each part's line puts it ([method line_of]; where it stands,
## for one with none): the same part named, the same place, the same turn.
## False where neither has a line, as [method _read_fit] has already asked.
func _lined_alike(a: Dictionary, b: Dictionary, at: Transform3D) -> bool:
	var read_as: Dictionary = world.kept_lines.get("read_as", {})
	if read_as.is_empty():
		return false
	var here: Array = _lined(a, read_as)
	var there: Array = _lined(b, read_as)
	if (here.size() == 3 and there.size() == 3) or str(here[1]) != str(there[1]):
		return false
	var laid: Transform3D = at * (here[0] as Transform3D)
	return laid.origin.distance_to((there[0] as Transform3D).origin) <= MIRROR_NEAR \
		and _turned_alike(laid.basis, (there[0] as Transform3D).basis)


## Where [param item]'s line puts it, and the part it names: [where, part]
## from its record ([method line_of]), else [where it stands, its part, false].
func _lined(item: Dictionary, read_as: Dictionary) -> Array:
	var brick: BrickWorld.Brick = world.get_brick(int(item.get("id", 0)))
	if brick != null:
		var line: Array = line_of(read_as, brick.origin, str(item["part"]))
		if not line.is_empty():
			return [(item["at"] as Transform3D) * (line[0] as Transform3D), str(line[1])]
	return [item["at"], str(item["part"]), false]


static func _turned_alike(x: Basis, y: Basis) -> bool:
	for axis: int in 3:
		var d: Vector3 = x[axis] - y[axis]
		if absf(d.x) > 0.002 or absf(d.y) > 0.002 or absf(d.z) > 0.002:
			return false
	return true


## The copies laid on others whose inner copies, their colours settled, a
## reference in the other's section places otherwise than they are.
func _placed_otherwise(ctx: Dictionary) -> Array:
	var out: Array = []
	var laid: Dictionary = ctx["laid"]
	for path: String in laid:
		var swap: Vector2i = laid[path][0]
		var inner: Dictionary = laid[path][1]
		for whole_a: String in inner:
			if _hands_of(str(inner[whole_a]), ctx) != _handed(_hands_of(whole_a, ctx), swap):
				out.append(path)
				break
	return out


## Whether the section of the copy at [param master] places the copy
## [param inside] it ("Wing#1", "Wing#1/Bolt#2"): it is directly in it, or
## each copy between is built in the steps of the one round it ([param
## units], as the save writes them).
func _placed_from(master: String, inside: String, units: Dictionary) -> bool:
	var below: PackedStringArray = segments(inside)
	var path: String = master
	for n: int in below.size() - 1:
		path = join(path, below[n])
		if not AuthorSteps.in_parent(world, path, units):
			return false
	return true


## The colour the copy at [param path] hands its parts of 16 as [param ctx]
## has it so far, -1 where its definition's copies are all placed in one.
static func _hands_of(path: String, ctx: Dictionary) -> int:
	var entry: Dictionary = (ctx["out"] as Dictionary)[path]
	return int(entry.get("colour", (ctx["hands"] as Dictionary).get(entry["def"], -1)))


## [param colour] of the first of two copies, in the second: [param swap]'s
## second colour for its first, else itself.
static func _handed(colour: int, swap: Vector2i) -> int:
	return swap.y if swap.x >= 0 and colour == swap.x else colour


## The colour [param a] shows that [param b] shows in another, as a copy
## placed in another colour shows its parts of 16: Vector2i(a's, b's) where
## [param a] has more of one colour and [param b] more of one other, (-1, -1)
## where each has as many of every colour, and (-2, -2) for any other
## difference, or for a first colour not [param fixed] (the one the copies
## of the definition hand theirs in already, -1 for none).
static func _colour_swap(a: Array, b: Array, fixed: int) -> Vector2i:
	var count: Dictionary = {}
	for item: Dictionary in a:
		count[int(item["color"])] = int(count.get(int(item["color"]), 0)) + 1
	for item: Dictionary in b:
		count[int(item["color"])] = int(count.get(int(item["color"]), 0)) - 1
	var lost: int = -1
	var gained: int = -1
	for colour: int in count:
		if int(count[colour]) == 0:
			continue
		if int(count[colour]) > 0:
			if lost >= 0:
				return Vector2i(-2, -2)
			lost = colour
		else:
			if gained >= 0:
				return Vector2i(-2, -2)
			gained = colour
	if lost < 0 and gained < 0:
		return Vector2i(-1, -1)
	if lost < 0 or gained < 0 or fixed >= 0 and lost != fixed:
		return Vector2i(-2, -2)
	return Vector2i(lost, gained)


## [param items] with each part in [param swap]'s second colour in its first,
## as laid on each other, "shown" the colour it is; [param items] itself
## where there is no swap.
static func _recoloured(items: Array, swap: Vector2i) -> Array:
	if swap.x < 0:
		return items
	return items.map(func(item: Dictionary) -> Dictionary:
		if int(item["color"]) != swap.y:
			return item
		var one: Dictionary = item.duplicate()
		one["color"] = swap.x
		one["shown"] = swap.y
		return one)


## [param held] ([method held_by_path]'s, for the first of two copies) as
## the second shows it ([method _handed]): each in [param swap]'s first
## colour, which the first's definition is written with in 16, in its second.
static func _held_handed(held: Dictionary, swap: Vector2i) -> Dictionary:
	if swap.x < 0:
		return held
	var out: Dictionary = {}
	for key: String in held:
		var cut: int = key.rfind("|")
		var as_key: String = key.substr(0, cut + 1) + str(_handed(key.substr(cut + 1).to_int(), swap))
		out[as_key] = int(out.get(as_key, 0)) + int(held[key])
	return out


## Each part of [param a] with the part of [param b] it lies on by [param
## fit] ([method exact_match]'s), in its colour, no further than [param
## near] LDU from it, [one, other] each; [] where one lies on none.
func _laid_pairs(a: Array, b: Array, fit: Dictionary, near: float) -> Array:
	var at: Transform3D = fit["at"]
	var mirrored: bool = bool(fit["mirrored"])
	var turned: bool = not bool(fit.get("bases", false))
	var by_part: Dictionary = {}
	for item: Dictionary in b:
		if not by_part.has(item["part"]):
			by_part[item["part"]] = []
		(by_part[item["part"]] as Array).append(item)
	var used: Dictionary = {}
	var out: Array = []
	for item: Dictionary in a:
		var laid: Dictionary = _mirrored(item) if mirrored else item
		var there: Transform3D = at * (laid["at"] as Transform3D)
		var hit: Dictionary = {}
		for other: Dictionary in by_part.get(laid["part"], []):
			if used.has(other["id"]) or int(other["color"]) != int(item["color"]) \
					or (other["at"] as Transform3D).origin.distance_to(there.origin) > near:
				continue
			if (other["at"] as Transform3D).basis.is_equal_approx(there.basis):
				hit = other
				break
			if hit.is_empty() and turned and _same_place(str(laid["part"]), there, other["at"]):
				hit = other
		if hit.is_empty():
			return []
		used[hit["id"]] = true
		out.append([item, hit])
	return out


## Whether [param held] (one copy's, [method held_by_path]) is all within
## [param of]: no kind more of it than [param of] has.
static func _holds_within(held: Dictionary, of: Dictionary) -> bool:
	for key: String in held:
		if int(held[key]) > int(of.get(key, 0)):
			return false
	return true


## What each copy holds of [param held] ([path, part, colour] each, the parts
## not on the baseplate by the copy they are in), at any depth: path -> how
## many of each, by the definitions of the copies below it it is in, its part
## and its colour ("Sub|3003|14"), so two copies whose inner copies are
## numbered apart hold alike.
static func held_by_path(held: Array) -> Dictionary:
	var out: Dictionary = {}
	for one: Variant in held:
		var own: PackedStringArray = segments(str((one as Array)[0]))
		var path: String = ""
		for n: int in own.size():
			path = join(path, own[n])
			var below := PackedStringArray()
			for segment: String in own.slice(n + 1):
				below.append(definition(segment))
			var key: String = "%s|%s|%d" % ["/".join(below), (one as Array)[1], int((one as Array)[2])]
			if not out.has(path):
				out[path] = {}
			(out[path] as Dictionary)[key] = int((out[path] as Dictionary).get(key, 0)) + 1
	return out


## The frame the copy at [param path] is written in where it is written as
## a definition ([method file_frames]), in the window's coordinates: a
## minifigure's as [param ctx]'s figures give it; a copy of a sub-model the
## file had, the frame the file gave it, as its parts read from the file say
## ([method _read_frames]); one the app made, the file's origin ([member
## lift] up from the window's), so a reopened model saves what it saved.
## Written at the window's origin, a model that opened below the ground, so
## stood up on it, wrote a sub-model the app made anew at every save after
## (a cable laid on a battery box set into the ground went "1 16 0 0 0",
## then "1 16 0 70 0"), and every sub-model of a file that framed it
## elsewhere: the castle's eleven, placed at "0 -8 0", 4,400 lines changed
## for one part put down (wirekeep, stepkeep2's flatq). And one whose parts
## were read but say no one frame (most of them moved apart) at the window's,
## as before.
static func _first_frame(ctx: Dictionary, path: String) -> Transform3D:
	var figures: Dictionary = ctx["figures"]
	if figures.has(path) or not path.contains("/") and figures.has(definition(path)):
		return _figure_frame(figures, path)
	var read: Dictionary = ctx.get("read", {})
	if not read.has(path):
		return ctx.get("origin", Transform3D.IDENTITY)
	return read[path] if read[path] is Transform3D else Transform3D.IDENTITY


## Where each copy whose parts were read from the file stands as the file
## framed it, in the window's coordinates: path -> the frame most of them
## say, each by where it stands now and where its line put it in its
## section, and the lines placing the copies between ([member BrickWorld
## .kept_lines]' "locals", LdrModel._read_locals); null where no one frame
## is said by more than half. A copy moved whole moves its frame; a part
## moved inside it is outvoted. A copy none of whose parts was read (made
## here, or put down from elsewhere) has none.
func _read_frames() -> Dictionary:
	var locals: Dictionary = world.kept_lines.get("locals", {})
	var votes: Dictionary = _votes(locals)
	if not locals.is_empty():
		for brick: BrickWorld.Brick in world.bricks():
			_read_vote(votes, brick, locals)
	return _read_said(votes)


## [param brick]'s say in [method _read_frames], into [param votes] ("box":
## path -> {frame's key -> [how many, the frame]}, "said": path -> how many
## of its parts said one): the frame of each copy round it it was read in
## (LdrModel.read_levels), from where it stands and the lines from that
## copy's section down to its own. A part taken out of a nested copy, put
## in a sub-assembly made in its copy or moved into another says nothing of
## the copies it is in now: the wing's engine taken apart voted the engine's
## frame for the wing, three of its parts to the wing's two, and the wing
## was written in it, every line of it changed (wkreview F4); a 3003 taken
## out of Car#1's wing split Car#1's votes, and Car#2 became Car's section.
func _read_vote(votes: Dictionary, brick: BrickWorld.Brick, locals: Dictionary) -> void:
	# Its own line first, the one test most parts stop at: a model's own
	# part, or one past a section's first few, has none kept.
	var origin: String = brick.origin
	if origin.is_empty() or not locals.has(origin.substr(origin.rfind("/") + 1).to_int()) \
			or scenery.has(brick.id):
		return
	var at: String = path_of(brick)
	if at.is_empty():
		return
	# Where its line puts it, which is not where it stands where the open put
	# it down otherwise (ModelStore._as_placed's read_as): a mirrored copy's
	# part in its reflection, often one turned to fill the same cells. Voted
	# where it stands, a wing placed by a mirror whose plate and brick stand
	# at its middle said a frame that does not mirror, beside its other copy:
	# the wing was written again from the other hand, every reference and
	# the 3003 off its middle with it (mirrorsave, wingfix2 N1). And one
	# whose line is no one's now ([method line_of]: swapped by Find and
	# Replace or Use what I own) says nothing, as a part moved out of its
	# copy says nothing: voted where it stands, in its reflection, three
	# 3065s put for a mirrored wing's 3004s outvoted its plate and brick, and
	# the wing was written from the other hand again (mirrorreview F2).
	var placed_at: Transform3D = brick.transform
	var read_as: Dictionary = votes["read_as"]
	if read_as.has(origin):
		var line: Array = line_of(read_as, origin, brick.part_id)
		if line.is_empty():
			return
		placed_at = brick.transform * (line[0] as Transform3D)
	var local := Transform3D.IDENTITY
	var boxes: Dictionary = votes["box"]
	var said: Dictionary = votes["said"]
	var levels: Array = LdrModel.read_levels(origin, at, world.kept_lines, world.section_files)
	var placed: Dictionary = votes["placed"]
	for n: int in levels.size():
		var level: Array = levels[n]
		var inner: int = int(level[1])
		if not locals.has(inner):
			return
		local = (locals[inner] as Transform3D) * local
		var frame: Transform3D = placed_at * local.affine_inverse()
		var copy: String = str(level[0])
		var box: Dictionary = boxes.get_or_add(copy, {})
		var entry: Array = box.get_or_add(_frame_key(frame), [0, frame])
		entry[0] = int(entry[0]) + 1
		said[copy] = int(said.get(copy, 0)) + 1
		# The line placing the copy, and the copy whose section has it: the
		# next level's, or the model's own ("") for a copy of the model's
		# section. Read where it is placed in a copy made round it since, or
		# a section the file had otherwise, it has none.
		if placed.has(copy):
			continue
		var outer: int = int(level[2])
		if n + 1 < levels.size():
			placed[copy] = [outer, str(levels[n + 1][0])]
		elif not copy.contains("/") and LdrModel.section_at(world.kept_lines, outer) \
				== str(world.kept_lines.get("main", "\n")):
			placed[copy] = [outer, ""]


## The votes of [method _read_vote], none yet, over [param locals] ([member
## BrickWorld.kept_lines]' "locals").
func _votes(locals: Dictionary) -> Dictionary:
	return {"box": {}, "said": {}, "placed": {}, "locals": locals,
		"origin": Transform3D(Basis.IDENTITY, lift.call()),
		"read_as": world.kept_lines.get("read_as", {})}


## What [param votes] ([method _read_vote]) say: path -> the frame more than
## half its parts said, else null. One that is where the file's lines put it
## (the frame of the copy its section is, the file's origin for the model's
## own, by the line placing it) is that frame exactly. Worked back from a
## part, a frame is a hair off it wherever the part is turned other than
## square: the robot's right arm, "1 16 0 0 0 1 0 0 0 1 0 0 0 1" in the file,
## was written "1 0 0.00000001 0 1.0000001 ...", then otherwise again at each
## save after a reopen (keepfix: stepkeep's robot, on wholekeep). A frame
## counts the votes of every frame a hair from it ([method _frames_near]),
## not only those its key rounds alike: a copy placed by a matrix the file
## rounded to three places has its parts' frames a hair apart either side of
## a key's rounding, and 10179-1's subModel-153 had 9, 8 and 1 of its 18 for
## three keys of one frame, none more than half, and was written at the
## model's origin, every line of it and the hose in it anew (wholewrite).
static func _read_said(votes: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var boxes: Dictionary = votes["box"]
	for path: String in boxes:
		var best: Array = [0, null]
		var box: Dictionary = boxes[path]
		for key: String in box:
			var said: int = 0
			for other: String in box:
				if other == key or _frames_near(box[key][1] as Transform3D, box[other][1] as Transform3D):
					said += int(box[other][0])
			if said > int(best[0]):
				best = [said, box[key][1]]
		out[path] = best[1] if int(best[0]) * 2 > int(votes["said"][path]) else null
	var placed: Dictionary = votes.get("placed", {})
	var locals: Dictionary = votes.get("locals", {})
	var paths: Array = out.keys()
	paths.sort_custom(func(a: String, b: String) -> bool: return a.count("/") < b.count("/"))
	for path: String in paths:
		if not (out[path] is Transform3D) or not placed.has(path) \
				or not locals.has(int(placed[path][0])):
			continue
		var parent: String = placed[path][1]
		var above: Variant = votes["origin"] if parent.is_empty() else out.get(parent)
		if not (above is Transform3D):
			continue
		var filed: Transform3D = (above as Transform3D) * (locals[int(placed[path][0])] as Transform3D)
		if _frames_near(filed, out[path]):
			out[path] = filed
	return out


## Whether [param a] and [param b] are one frame but for a hair: their places
## within a hundredth of an LDU, their turns within a thousandth, as [method
## _frame_key] keys them.
static func _frames_near(a: Transform3D, b: Transform3D) -> bool:
	if a.origin.distance_to(b.origin) > 0.01:
		return false
	for axis: int in 3:
		if (a.basis[axis] - b.basis[axis]).length() > 0.001:
			return false
	return true


## [param frame] as a key two frames a hair apart share: its place to a
## hundredth of an LDU, its turn to a thousandth.
static func _frame_key(frame: Transform3D) -> String:
	var b: Basis = frame.basis
	var words := PackedStringArray()
	for v: Vector3 in [frame.origin]:
		for x: float in [v.x, v.y, v.z]:
			words.append(str(snappedf(x, 0.01) + 0.0))
	for v: Vector3 in [b.x, b.y, b.z]:
		for x: float in [v.x, v.y, v.z]:
			words.append(str(snappedf(x, 0.001) + 0.0))
	return " ".join(words)


## The frame a minifigure stands in (ModelStore.figure_frames, by group),
## for a path that is one: "Guard 2#1" is the figure "Guard 2".
static func _figure_frame(figures: Dictionary, path: String) -> Transform3D:
	if figures.has(path):
		return figures[path]
	if not path.contains("/") and figures.has(definition(path)):
		return figures[definition(path)]
	return Transform3D.IDENTITY


## The line [param read_as] ([member BrickWorld.kept_lines]' "read_as",
## ModelStore._as_placed's) has for the part put down from [param origin],
## while it is still that part's: [the turn and shift from where the part
## stands to where its line puts it, in the part's own axes; the part the
## line names], or [] where it has none, or none now. A record holds while
## the part there is the one it was put down as: in its own axes, it moves,
## turns and is recoloured with the part, and the Mirror tool mirrors it with
## the part (Builder._lines_mirrored). A part swapped for another (Find and
## Replace, Use what I own, a session's replace_parts) keeps its origin, not
## its line: the line names what was there.
static func line_of(read_as: Dictionary, origin: String, part_id: String) -> Array:
	var record: Array = read_as.get(origin, [])
	if record.is_empty() or str(record[0]) != part_id:
		return []
	return [record[1], record[2]]


## Each part written in the section of a copy written as a definition
## ([method file_frames]'s "master"s) made the line its section has for it
## in the frame the copy is written in. Where the part's line still holds
## ([method line_of]) and does not mirror in that frame (the line's hand is
## the frame's), the part its line named as the line placed it, whatever the
## frame's hand: a copy placed by a mirror (mirrorsave), and one a Mirror of
## the tool left turned rather than mirrored, its parts standing as the
## Mirror's image of their reflections (a symmetric plate turned a half on
## itself). Written as they stood there, every line of such a wing went out
## turned half round, "1 1 0 -8 0 -1 0 0 0 1 0 0 0 -1 3034.dat" for the
## file's "1 1 0 -8 0 1 0 0 0 1 0 0 0 1 3034.dat" (mirrorreview F1). In a
## frame that does not reflect the line is the part's only where it names
## the part as it stands: a number the library moved (41770, put down as
## 41770a) goes out as the number it moved to, as a plain copy's always has.
## Otherwise, in a frame that reflects, the part's reflection's reflection
## (Mirror.image, which gives a part mirrored back as it was): written as it
## stands, in its reflection (unmirror), its line in the section would
## reflect. In one that does not, as it stands. [param placements] are
## changed in place, in the file's coordinates, as [param instances]' frames
## are; the part names written that were not the parts', returned.
static func as_lined(placements: Array, instances: Dictionary, unit_steps: Dictionary,
		read_as: Dictionary, library: PartLibrary) -> PackedStringArray:
	var frames: Dictionary = {}
	var reflecting: bool = false
	for path: String in instances:
		var entry: Dictionary = instances[path]
		if bool(entry.get("master", false)):
			frames[path] = entry["frame"]
			reflecting = reflecting or (entry["frame"] as Transform3D).basis.determinant() < 0.0
	var named := PackedStringArray()
	if frames.is_empty() or read_as.is_empty() and not reflecting:
		return named
	for item: Variant in placements:
		var placement: LdrModel.Placement = item
		# A part with no line kept is written as it stands in a frame that
		# does not reflect: the one test most parts stop at.
		if not reflecting and not read_as.has(placement.origin):
			continue
		var home: String = LdrModel._home_in(placement.unit, unit_steps)
		if not frames.has(home):
			continue
		var frame: Transform3D = frames[home]
		var reflects: bool = frame.basis.determinant() < 0.0
		var was: String = placement.part_id
		var line: Array = line_of(read_as, placement.origin, placement.part_id)
		if not line.is_empty() and ((line[0] as Transform3D).basis.determinant() < 0.0) == reflects \
				and (reflects or str(line[1]) == placement.part_id):
			placement.transform = placement.transform * (line[0] as Transform3D)
			placement.part_id = str(line[1])
		elif reflects:
			var image: Dictionary = Later.script(&"Mirror").image(library, placement.part_id,
				(frame * LdrModel.REFLECT_X).affine_inverse() * placement.transform, 0, 0.0)
			placement.part_id = image["part"]
			placement.transform = frame * (image["at"] as Transform3D)
		if placement.part_id != was:
			named.append(placement.part_id)
	return named


## A part read from a mirrored reference, made one that can be built: its
## other hand where it has one, where its reflection is. A number the
## library moved (41770 to 41770a) as the part it moved to, where its stub
## puts it (PartLibrary.moved_by): named "Moved to 41770a", it had no other
## hand, and a mirrored copy's left wedge plate came back a left one turned,
## not the right one (copyfaults3). And in the colour its stub draws it in,
## where it gives one (ModelStore.as_moved): 86037a's 4548064b white in a
## mirrored copy as its 4548064a is in a plain one (mvfix).
static func unmirror(placement: LdrModel.Placement, library: PartLibrary) -> void:
	var real: String = library.resolve(placement.part_id)
	var local: Transform3D = placement.local
	if real != placement.part_id:
		local = local * library.moved_by(placement.part_id)
		var stub_colour: int = library.moved_colour(placement.part_id)
		if stub_colour >= 0:
			placement.color_code = stub_colour
	var image: Dictionary = Later.script(&"Mirror").image(library, real, local, 0, 0.0)
	placement.part_id = image["part"]
	var at: Transform3D = placement.frame * (image["at"] as Transform3D)
	placement.transform = Builder._tidy(at, BrickLattice.is_square_to_grid(at.basis))
	placement.mirrored = false
