## A quick build's template with parts posed on a joint hangs them there as
## the studio reads joints, so its brief's "drag one and it turns" is true
## (weeks0222, 2026-12-29: Little robot's arms on their shoulders' balls).
##
##   godot --headless --path . --script src/dev/week_joints_probe.gd
##
## Each week written ahead with posed parts (api/_prompt_plan.js posed) is
## laid by api/_prompts.js templateText through node, as the hourly run lays
## it, opened as a file, and its joints read as a drag reads them (Bodies):
## - every posed arm (14418) is a body of its own, hanging on a ball link to
##   a part of the start (its shoulder), one raised and one lowered;
## - the eyes posed on the head's face studs (98138 on 11211) each hang on a
##   stud of it, as a round tile on one stud turns on it;
## - nothing else in the template hangs on a joint: what the start lays on
##   the plate is held to it;
## - a template laid with an arm a stud off its ball (the check's own, never
##   the plan's) hangs nothing there: the reading tells a seated arm from one
##   that only looks it.
extends SceneTree

var _failures: int = 0
var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("week_joints probe: SKIPPED, no catalogue")
		quit(3)
		return
	_world = BrickWorld.new()
	_world.library = _library
	get_root().add_child(_world)
	_builder = Builder.new()
	_builder.world = _world
	_builder.library = _library
	get_root().add_child(_builder)
	_store = ModelStore.new()
	_store.world = _world
	_store.library = _library
	_store.builder = _builder
	_store.keeps = false
	await process_frame
	var weeks: Array = _posed_weeks()
	if weeks.is_empty():
		print("week_joints probe: SKIPPED, node could not lay the plan's templates")
		quit(3)
		return
	for week: Dictionary in weeks:
		print("\n  %s (%s): %d arms posed" % [week["title"], week["seed"], int(week["posed"])])
		_store.open_text(str(week["text"]), "%s-template.ldr" % week["seed"])
		await process_frame
		_posed_on_balls(int(week["posed"]), true)
		# The same template with its first arm a stud out from its ball.
		var lines: PackedStringArray = str(week["text"]).split("\n")
		var moved: bool = false
		for k: int in lines.size():
			var f: PackedStringArray = lines[k].split(" ", false)
			if not moved and f.size() == 15 and f[0] == "1" and f[14] == str(week["socket_part"]):
				f[2] = str(float(f[2]) - 20.0)
				lines[k] = " ".join(f)
				moved = true
		print("    ...and with its first posed part a stud off its joint")
		_store.open_text("\n".join(lines), "%s-off.ldr" % week["seed"])
		await process_frame
		_posed_on_balls(int(week["posed"]) - 1, false)
	print("")
	print("%d FAILED" % _failures if _failures else
		"each arm of a week's template hangs on its ball, each eye on its stud, and nothing else moves")
	quit(1 if _failures else 0)


## The weeks of the plan with posed parts, each {seed, title, text, posed,
## socket_part}: their templates as api/_prompts.js lays them.
func _posed_weeks() -> Array:
	var at := func(path: String) -> String:
		return "file://" + ProjectSettings.globalize_path("res://" + path)
	# A file of its own, not node -e: node reached through a shell wrapper
	# read the code's quotes and braces as the shell's (2026-12-29).
	var script: String = ProjectSettings.globalize_path("user://week_joints.mjs")
	var file := FileAccess.open(script, FileAccess.WRITE)
	file.store_string("import { WEEKS } from '%s';\nimport { templateText } from '%s';\n" % [at.call("api/_prompt_plan.js"),
		at.call("api/_prompts.js")]
		+ "process.stdout.write(JSON.stringify(WEEKS.filter((w) => (w.posed || []).length).map((w) => ({ seed: w.seed,\n"
		+ "  title: w.title, text: templateText(w), posed: w.posed.filter((p) => p[0] === '14418').length,\n"
		+ "  socket_part: '14418.dat' }))));\n")
	file.close()
	var out: Array = []
	var code_run: int = OS.execute("node", [script], out, true)
	if code_run != 0 or out.is_empty():
		print("    node said: %s" % (str(out[0]).left(400) if not out.is_empty() else "nothing"))
		return []
	var said: Variant = JSON.parse_string(str(out[0]))
	return said if said is Array else []


## The model's joints as a drag reads them: [param seated] arms each a body
## of its own on a ball link to the start, its eyes each on a stud link to
## its head (a round tile on one stud turns on it), and nothing else on a
## joint. [param all_seated] false: one arm is off its joint, so it is held by
## nothing, and only the other hangs on a ball.
func _posed_on_balls(seated: int, all_seated: bool) -> void:
	var bodies: Bodies = Bodies.read(_world, _library, _builder.lattice, _store.scenery, _builder.locked)
	var on_balls: int = 0
	var on_face: int = 0
	var said := PackedStringArray()
	for body: Variant in bodies.parent_link:
		var link: Bodies.Link = bodies.parent_link[body]
		var ids: PackedInt64Array = bodies.members.get(body, PackedInt64Array())
		var parts := PackedStringArray()
		for id: int in ids:
			parts.append(_world.get_brick(id).part_id)
		var held_by := PackedStringArray()
		for pair: Variant in link.pairs:
			for id: Variant in pair:
				if not ids.has(int(id)):
					held_by.append(_world.get_brick(int(id)).part_id)
		said.append("%s %s %s" % ["+".join(parts), link.words(), "+".join(held_by)])
		if link.kind == "ball" and parts.size() == 1 and parts[0] == "14418" and held_by.has("14417"):
			on_balls += 1
		# An eye drawn on its stud but held by nothing would be a body on no
		# link at all, and the roots below would count it.
		if link.kind == "stud" and parts.size() == 1 and parts[0] == "98138" and held_by.has("11211"):
			on_face += 1
	print("    on a joint: %s" % (", ".join(said) if not said.is_empty() else "nothing"))
	_check(on_balls == seated, "%d arm%s on its shoulder's ball, each a body of its own (%d found)"
		% [seated, "" if seated == 1 else "s", on_balls])
	_check(on_face == 2, "its 2 eyes each on a stud of its head's face (%d found)" % on_face)
	_check(bodies.parent_link.size() == seated + on_face, "nothing else hangs on a joint (%d bodies on one)"
		% bodies.parent_link.size())
	if all_seated:
		var roots: int = bodies.members.size() - bodies.parent_link.size()
		_check(roots == 1, "the plate and the start are one body, the rest hanging from it (%d bodies, %d on no joint)"
			% [bodies.members.size(), roots])
