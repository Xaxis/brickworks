## Can a built model be changed without being described again?
##
##   godot --headless --path . --script src/dev/edit_probe.gd
##
## The old answer to "make the roof blue" was to re-emit every
## placement with one colour changed. That is expensive for a large
## model and lossy for any model: a list rewritten from a description
## of itself drifts, and the change asked for arrives with a dozen
## nobody asked for.
##
## What matters here is that a patch touches what it names and nothing
## else, that a patch which would not stand up changes nothing at all,
## and that a brick somebody placed by hand is still theirs afterwards.
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	var library := PartLibrary.new()
	if not library.load_catalogue():
		print("no catalogue")
		quit(1)
		return

	var world := BrickWorld.new()
	world.library = library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)
	await process_frame

	# Three bricks in a stack, built the ordinary way.
	var start := Assistant.Model.new()
	for y: int in 3:
		start.placements.append(Assistant.Placement.from_dict({
			"part": "3001", "color": 4, "x": 0, "y": y * 3, "z": 0}))
	assistant._apply(start)
	var ids: Array = _ids(world)
	print("  built %d bricks: %s" % [ids.size(), ids])
	print("")

	# A colour change touches one brick and leaves the rest alone.
	_edit(assistant, "recolour the middle brick", {
		"recolor": [{"bricks": [ids[1]], "color": 1}]})
	_expect_colours(world, "one blue among two red", [4, 1, 4])

	# And the numbers survive it. This is the whole reason the edit is a
	# diff rather than a rebuild: a model that reads the numbers once
	# and then makes two changes has its second change land on whatever
	# holds those numbers afterwards. Renumber, and that is other
	# bricks, silently.
	if _ids(world) == ids:
		print("        the numbers are still the numbers")
	else:
		_failures += 1
		print("  FAIL  editing renumbered the model: %s became %s"
			% [ids, _ids(world)])

	# Taking the top one off leaves two standing.
	_edit(assistant, "remove the top brick", {"remove": [ids[2]]})
	_expect_count(world, "two left", 2)

	# Adding puts it back.
	_edit(assistant, "add one on top", {"add": [
		{"part": "3001", "color": 14, "x": 0, "y": 6, "z": 0}]})
	_expect_count(world, "three again", 3)

	# A move that would leave a brick in mid-air is refused, and refusing
	# it must leave the model exactly as it was rather than half-changed.
	var before: Array = _shape(world)
	_edit(assistant, "shove the top brick into the air", {
		"move": [{"bricks": [_ids(world)[2]], "dy": 6}]}, false)
	if _shape(world) == before:
		print("  ok    a refused change left the model untouched")
	else:
		_failures += 1
		print("  FAIL  a refused change altered the model")

	# A brick placed by hand stays the person's across an edit, or the
	# next design would quietly throw it away as its own work.
	var hand: int = world.add_brick("3005", 2, Transform3D(
		Basis.IDENTITY, Vector3(100, 24, 20)))
	builder.register(hand, "3005", world.get_brick(hand).transform)
	var mine_before: int = assistant.built_count()
	_edit(assistant, "recolour a brick with one placed by hand present", {
		"recolor": [{"bricks": [_ids(world)[0]], "color": 2}]})
	if assistant.built_count() == mine_before:
		print("  ok    the hand-placed brick is still not the assistant's")
	else:
		_failures += 1
		print("  FAIL  the assistant adopted a brick it did not place "
			+ "(%d then, %d now)" % [mine_before, assistant.built_count()])

	# An edit made while a streamed sketch is on the baseplate.
	#
	# The sketch is ordinary bricks with ordinary numbers, and an edit
	# is built from a reading of the world that includes them. Treating
	# them as a separate thing to be cleared first deleted the bricks
	# the edit had just asked to keep.
	# clear_built leaves the hand-placed brick alone, which is the whole
	# point of it, so that one is still standing here.
	assistant.clear_built()
	var by_hand: int = world.brick_count()
	var sketch: Array[Assistant.Placement] = []
	for y: int in 3:
		sketch.append(Assistant.Placement.from_dict({
			"part": "3001", "color": 2, "x": 0, "y": y * 3, "z": 0}))
	assistant._begin_sketch()
	for placement: Assistant.Placement in sketch:
		assistant._sketch_one(placement)
	if world.brick_count() != by_hand + 3:
		_failures += 1
		print("  FAIL  the sketch put %d bricks up, wanted %d"
			% [world.brick_count(), by_hand + 3])

	var sketched_ids: Array = _ids(world)
	_edit(assistant, "recolour a brick that is still only a sketch", {
		"recolor": [{"bricks": [sketched_ids[0]], "color": 14}]})
	if world.brick_count() == by_hand + 3 and _ids(world) == sketched_ids:
		print("        all three survived, with their numbers")
	else:
		_failures += 1
		print("  FAIL  editing a sketch left %d bricks, wanted %d: %s"
			% [world.brick_count(), by_hand + 3, _ids(world)])
	if assistant.built_count() == 3:
		print("        and the assistant owns all three")
	else:
		_failures += 1
		print("  FAIL  the assistant owns %d of 3 after editing its sketch"
			% assistant.built_count())

	print("")
	_someone_elses_bricks(assistant, world, builder, library)
	_unknown_numbers(assistant, world)
	_pieces(assistant)
	await _a_model_that_was_already_there(assistant, world, builder)

	print("")
	if _failures == 0:
		print("a model can be changed in place")
	else:
		print("%d FAILURE(S)" % _failures)
	quit(1 if _failures else 0)


func _ids(world: BrickWorld) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		out.append(brick.id)
	out.sort()
	return out


func _shape(world: BrickWorld) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		out.append("%s %d %s" % [
			brick.part_id, brick.color_code, brick.transform.origin])
	out.sort()
	return out


func _edit(assistant: Assistant, what: String, args: Dictionary,
		want_ok: bool = true) -> void:
	var edited: Assistant.Model = assistant._edit(args)
	# An edit is the whole of what will be on the baseplate, which is
	# what the second argument says. Without it the check puts the
	# hand-placed brick into the lattice as something to avoid, and the
	# edit — which contains that brick — is refused for overlapping it.
	var verdict: Dictionary = assistant._check(edited, true)
	var ok: bool = bool(verdict["ok"])
	if ok:
		assistant._apply_edit(edited)
	if ok == want_ok:
		print("  ok    %s — %s" % [what, verdict["summary"]])
	else:
		_failures += 1
		print("  FAIL  %s: wanted %s, got %s" % [
			what, "applied" if want_ok else "refused", verdict["summary"]])


func _expect_count(world: BrickWorld, what: String, want: int) -> void:
	if world.brick_count() == want:
		print("        %s" % what)
	else:
		_failures += 1
		print("  FAIL  %s: %d bricks, wanted %d"
			% [what, world.brick_count(), want])


func _expect_colours(world: BrickWorld, what: String, want: Array) -> void:
	var got: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		got.append(brick.color_code)
	got.sort()
	var wanted: Array = want.duplicate()
	wanted.sort()
	if got == wanted:
		print("        %s" % what)
	else:
		_failures += 1
		print("  FAIL  %s: colours %s, wanted %s" % [what, got, wanted])


## An edit that names nothing real must say so rather than say "done".
func _unknown_numbers(assistant: Assistant, world: BrickWorld) -> void:
	var edited: Assistant.Model = assistant._edit({
		"recolor": [{"bricks": [90001, 90002], "color": 1}]})
	if assistant._touched == 0 and assistant._unknown.size() == 2:
		print("  ok    an edit that names nothing real changes nothing")
	else:
		_failures += 1
		print("  FAIL  an edit naming two bricks that do not exist "
			+ "touched %d and reported %d unknown"
			% [assistant._touched, assistant._unknown.size()])
	if edited.placements.size() != world.brick_count():
		_failures += 1
		print("  FAIL  it also changed how many bricks there are")


## And a design in two halves is refused unless the half apart is named.
##
## A remark let the held-out sports car finish with a nameplate lying loose
## on the ground in front of it, saying every check passed. A piece apart is
## an item of its own (a stand, a sign) only when an assembly names it.
func _pieces(assistant: Assistant) -> void:
	# A stack of twelve, and one brick on the ground four studs from it: a part
	# a twelfth of the model's size, standing apart.
	var model := Assistant.Model.new()
	for n: int in 12:
		model.placements.append(Assistant.Placement.from_dict(
			{"part": "3001", "color": 4, "x": 0, "y": 3 * n, "z": 0}))
	model.placements.append(Assistant.Placement.from_dict(
		{"part": "3001", "color": 1, "x": 6, "y": 0, "z": 0}))
	var apart: Assistant.Placement = model.placements[-1]
	var verdict: Dictionary = assistant._check(model, true)
	_said("a model in two halves is counted as two pieces",
		int(verdict.get("pieces", 0)) == 2, "%d" % int(verdict.get("pieces", -1)))
	_said("and the half apart that nothing names is refused as loose: %s"
		% verdict["summary"], not bool(verdict["ok"])
		and (verdict["kinds"] as Array).has("loose") and int(verdict["loose"]) == 1
		and str(verdict["feedback"]).contains("name it"), verdict["summary"])
	# Named in a box of its own: an item, not a part come off.
	var plate: Array[Dictionary] = [{"name": "nameplate", "where": {"x_from": 5, "x_to": 9}}]
	model.assemblies = plate
	verdict = assistant._check(model, true)
	_said("named in an assembly of its own it stands apart as an item: %s, %s"
		% [verdict["summary"], ", ".join(PackedStringArray(verdict["items"]))],
		bool(verdict["ok"]) and int(verdict["loose"]) == 0
		and PackedStringArray(verdict["items"]).has("nameplate"), verdict["summary"])
	# Named inside a bigger box named first, the bonnet's that runs on past
	# the bumper: its own, the smaller. The held-out car was told twice its
	# named nameplate was loose.
	var nested: Array[Dictionary] = [{"name": "bonnet", "where": {"x_from": -1, "x_to": 8}},
		{"name": "nameplate", "where": {"x_from": 5, "x_to": 7}}]
	model.assemblies = nested
	verdict = assistant._check(model, true)
	_said("named in a box inside a bigger one named first, it is the smaller's: %s, %s"
		% [verdict["summary"], ", ".join(PackedStringArray(verdict["items"]))],
		bool(verdict["ok"]) and PackedStringArray(verdict["items"]).has("nameplate"),
		verdict["summary"])
	# Named in a box that holds the model too: still loose.
	var all: Array[Dictionary] = [{"name": "everything", "where": {}}]
	model.assemblies = all
	verdict = assistant._check(model, true)
	_said("a box holding the model as well does not name it apart: %s"
		% verdict["summary"], not bool(verdict["ok"]), verdict["summary"])
	# A file's sub-model names it the same way.
	model.assemblies = []
	apart.group = "Stand"
	verdict = assistant._check(model, true)
	_said("a file's sub-model names it too: %s" % verdict["summary"],
		bool(verdict["ok"]) and int(verdict["loose"]) == 0, verdict["summary"])
	# And a piece of the person's own is theirs to leave.
	apart.group = ""
	apart.mine = false
	verdict = assistant._check(model, true)
	_said("a piece of the person's own beside the design is left alone: %s"
		% verdict["summary"], bool(verdict["ok"]), verdict["summary"])
	# A piece of a size with the model is a scene's other thing, said as before.
	apart.mine = true
	for n: int in 11:
		model.placements.append(Assistant.Placement.from_dict(
			{"part": "3001", "color": 1, "x": 6, "y": 3 * (n + 1), "z": 0}))
	verdict = assistant._check(model, true)
	_said("a second stack as big is a scene, said and not refused: %s"
		% verdict["summary"], bool(verdict["ok"])
		and str(verdict["feedback"]).contains("pieces that nothing joins"), verdict["summary"])
	# Against the model and joined to nothing: a stack of eleven plates
	# standing against a tower of a hundred, touching it. The held-out owl
	# finished in seven pieces side by side, told only how many: now each is
	# said where it is, and how to join it.
	var beside := Assistant.Model.new()
	for n: int in 100:
		beside.placements.append(Assistant.Placement.from_dict(
			{"part": "3020", "color": 4, "x": 0, "y": n, "z": 0}))
	for n: int in 11:
		beside.placements.append(Assistant.Placement.from_dict(
			{"part": "3020", "color": 1, "x": 4, "y": n, "z": 0}))
	verdict = assistant._check(beside, true)
	# Counted as the booklet counts, "11 × 3020", since every part's words went
	# through PartWords (9cead6c29): "11 x 3020" reads as a size. This line
	# read "x" from then on and failed with only the summary to show, which
	# looked like the piece missed; the why says what was read.
	_said("a piece against the model that nothing joins is said where it is: %s"
		% verdict["summary"], int(verdict["pieces"]) == 2
		and str(verdict["feedback"]).contains("11 parts (11 × 3020) with corners from x 4")
		and str(verdict["feedback"]).contains("reaches across"),
		"%d pieces: %s" % [int(verdict["pieces"]), str(verdict["pieces_said"]).replace("\n", " ")])
	# A plate across the joint, in the layer over where the two meet, makes it one.
	beside.placements[11] = Assistant.Placement.from_dict(
		{"part": "3020", "color": 4, "x": 2, "y": 11, "z": 0})
	verdict = assistant._check(beside, true)
	_said("...and a plate laid across the joint joins it: %s, %d pieces"
		% [verdict["summary"], int(verdict["pieces"])], bool(verdict["ok"])
		and int(verdict["pieces"]) == 1, verdict["summary"])
	# An edit names one: assemblies on edit_model.
	var named: Array[Dictionary] = Assistant._read_assemblies({"assemblies": [
		{"name": "stand", "x_from": 9, "x_to": 13, "z_from": 0, "z_to": 2}]})
	_said("edit_model reads an assembly to name", named.size() == 1
		and str(named[0]["name"]) == "stand", str(named))


func _said(what: String, ok: bool, why: String) -> void:
	if ok:
		print("  ok    " + what)
	else:
		_failures += 1
		print("  FAIL  %s (%s)" % [what, why])


## A submitted design does not get to stand where somebody else's brick
## already is.
##
## A submission replaces the assistant's work and leaves the rest of the
## baseplate alone, so the check has to know about the rest of the
## baseplate. Checking against an empty lattice declared a design
## buildable while it was sitting inside a brick the person had placed,
## and then registered over its cells — leaving that brick holding no
## cells at all once the assistant's next design released them.
func _someone_elses_bricks(assistant: Assistant, world: BrickWorld,
		builder: Builder, library: PartLibrary) -> void:
	assistant.clear_built()
	for brick: BrickWorld.Brick in world.bricks().duplicate():
		builder.lattice.release(brick.id)
		world.remove_brick(brick.id)

	var at := Transform3D(Basis.IDENTITY, Vector3(40.0, 24.0, 20.0))
	var hand: int = world.add_brick("3001", 2, at)
	builder.register(hand, "3001", at)

	var model := Assistant.Model.new()
	model.placements.append(Assistant.Placement.from_dict(
		{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0}))
	var verdict: Dictionary = assistant._check(model)
	if bool(verdict["ok"]):
		_failures += 1
		print("  FAIL  a design standing inside a hand-placed brick "
			+ "was called buildable")
	else:
		print("  ok    a design cannot stand where somebody else's brick is")

	# And one beside it is fine.
	var beside := Assistant.Model.new()
	beside.placements.append(Assistant.Placement.from_dict(
		{"part": "3001", "color": 4, "x": 8, "y": 0, "z": 0}))
	if bool(assistant._check(beside)["ok"]):
		print("  ok    and one beside it is fine")
	else:
		_failures += 1
		print("  FAIL  a design clear of it was refused anyway: %s"
			% assistant._check(beside)["feedback"])

	builder.lattice.release(hand)
	world.remove_brick(hand)


## Can a model somebody already has be changed at all?
##
## models/car.ldr ships with this app and opens on a first visit. It has
## wheels: thirteen tyres at y=-3, which is where wheels go, and a tyre
## fits around a hub, which a cover made of boxes cannot express. So the
## car read as fourteen problems, and asking to change the colour of one
## brick on it came back "Not applied — the model would not hold
## together", listing thirteen wheels the edit never touched and nine
## overlaps that are not faults. A fault nobody can act on is not a
## fault: a check reports what this design is doing, not what it found
## already standing.
##
## The other half matters as much. What was already there is still in
## the lattice, so a brick this design places inside it, or below the
## ground, is refused exactly as before.
func _a_model_that_was_already_there(assistant: Assistant,
		world: BrickWorld, builder: Builder) -> void:
	print("")
	print("  a model that was already there, with faults of its own")
	world.clear()
	builder.lattice.clear()
	assistant.forget_built()

	# Placed the way opening a file places them: already there, nobody's
	# design. One below the ground and two in the same place, which is
	# what a wheel and its tyre look like to a cover made of boxes.
	#
	# Positioned through the same transform a placement goes through,
	# because doing the arithmetic by hand gets it wrong: a part's
	# origin is not the corner a placement names, so a brick written at
	# x=8 by hand landed two studs from where a placement at x=8 would
	# be and the check that was meant to find an overlap found open air.
	var mesh: Lbm.PartMesh = assistant.library.mesh_for("3001")
	var sunken: Array[int] = []
	for at: Array in [[0, -3, 0], [8, 0, 0], [8, 0, 0], [16, 0, 0]]:
		var spot: Assistant.Placement = Assistant.Placement.from_dict({
			"part": "3001", "color": 4,
			"x": at[0], "y": at[1], "z": at[2]})
		var where: Transform3D = assistant._transform(spot, mesh)
		var made: int = world.add_brick("3001", 4, where)
		if made != 0:
			builder.register(made, "3001", where)
			sunken.append(made)
	if sunken.size() < 4:
		_failures += 1
		print("  FAIL  only %d of the four went in" % sunken.size())
		return

	var standing: Dictionary = assistant._check(
		assistant._model_from_world(), true)
	if bool(standing["ok"]):
		print("  ok    it is not called broken for what it already was")
	else:
		_failures += 1
		print("  FAIL  %s: %s" % [standing["summary"],
			str(standing["feedback"]).substr(0, 180).replace("\n", " ")])

	var answer: Variant = await assistant.use_tool("edit_model",
		{"recolor": [{"bricks": [sunken[3]], "color": 1}]})
	var said: String = str(answer) if answer is String else "a picture"
	if said.begins_with("Done"):
		print("  ok    ...and one brick on it can be recoloured")
	else:
		_failures += 1
		print("  FAIL  the edit was refused: %s"
			% said.substr(0, 180).replace("\n", " "))

	# And the strictness that matters is untouched.
	var newcomer := Assistant.Model.new()
	newcomer.placements.append(Assistant.Placement.from_dict(
		{"part": "3001", "color": 7, "x": 8, "y": 0, "z": 0}))
	if not bool(assistant._check(newcomer)["ok"]):
		print("  ok    a new brick inside one of them is still refused")
	else:
		_failures += 1
		print("  FAIL  a new brick was allowed inside a brick that is "
			+ "really there")

	var underground := Assistant.Model.new()
	underground.placements.append(Assistant.Placement.from_dict(
		{"part": "3001", "color": 7, "x": 40, "y": -1, "z": 0}))
	var below: String = str(assistant._check(underground)["feedback"])
	if below.contains("below the ground"):
		print("  ok    and a new brick below the ground is still refused")
	else:
		_failures += 1
		print("  FAIL  a new brick below the ground was allowed: %s"
			% below.substr(0, 140).replace("\n", " "))

	world.clear()
	builder.lattice.clear()
	assistant.forget_built()
