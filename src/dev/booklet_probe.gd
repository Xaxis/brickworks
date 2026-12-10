## Does the booklet read like a booklet?
##
##   godot --path . --resolution 1200x800 --script src/dev/booklet_probe.gd
##
## Needs a window: every picture in it is drawn (BookletStudio), and a
## headless run has nothing to draw with. Leaves the booklets it made in
## shots/booklet/ to open and look at, which is the real test.
##
## The booklet it replaced passed every check that existed: it had a
## picture for every step and a line of parts under it. Each picture was
## of the whole 32 x 32 baseplate with the model small in the middle, the
## parts were words, and nothing in it was built on the side. So this
## asks what a reader would:
##
##   is each step's picture of the model — the model filling the space
##   it is given, the new parts inside the picture and in view?
##   does each step have a parts box with a picture of every part, and
##   do the counts in it add up to what the step adds?
##   is a sub-assembly built in a callout, "2x" for two, with an arrow to
##   each copy? a figure in its own callout?
##   when a step's parts are behind the model, is it turned round?
##   is a section that touches nothing built before drawn on its own?
##   does the timeline number its steps as the booklet does?
##   does a model with its author's steps get a booklet in those steps?
##   does every page fit its sheet (Booklet.PAGE inside A4 and Letter)?
##   is each part in a parts box drawn from the side that tells it from
##   its look-alikes: a dish and an inverted slope turned over?
##   is each step turned as its author's ROTSTEP says: a roll, ABS, ADD,
##   END and x 180, held for the steps after it, and in a callout? and in a
##   file with none, a step whose parts go on from below turned over?
extends SceneTree

var _failures: int = 0
var _library: PartLibrary


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/booklet"))

	_assert("a page fits landscape A4 and Letter with 5 mm to spare",
		Booklet.PAGE.x + 10.0 <= 279.4 and Booklet.PAGE.y + 10.0 <= 210.0)

	await _shed()
	await _house()
	await _turned()
	await _apart()
	await _authored()
	await _telling()
	await _rotsteps()
	await _from_below()
	await _the_button()

	print("")
	print("%d failed" % _failures if _failures else "the booklet reads like a booklet")
	quit(1 if _failures else 0)


## The shed of instructions_probe: two windows from one sub-model and a
## figure. Callouts, "2x", arrows, and the timeline's numbers.
func _shed() -> void:
	var world: BrickWorld = _world_of(LdrModel.parse(_SHED, "shed.ldr"))
	var made: Array = await _make(world, "shed")
	var maker: BookletMaker = made[0]
	var html: String = made[1]
	print("\n  a shed with two windows and a figure")
	_pictures("shed", maker)
	_parts_boxes("shed", maker, html)
	var windows: Booklet.Callout = null
	var figure: Booklet.Callout = null
	var attach: Booklet.Entry = null
	for entry: Booklet.Entry in _entries(maker):
		if entry.callout == null:
			continue
		if entry.callout.times == 2:
			windows = entry.callout
			attach = entry
		else:
			figure = entry.callout
	_assert("the windows are built in a callout, 2x", windows != null)
	if windows != null:
		_assert("...with a picture for each of its steps (%d of %d)" % [
			windows.images.size(), windows.cells.size()],
			windows.cells.size() >= 1 and windows.images.size() == windows.cells.size()
			and Array(windows.images).all(func(uri: String) -> bool: return uri.length() > 100))
		_assert("...and an arrow to each window (%d)" % attach.arrows.size(),
			attach.arrows.size() == 2)
		var inside: bool = true
		for arrow: Array in attach.arrows:
			inside = inside and attach.rect.has_point(arrow[1])
		_assert("...that ends on the step's picture", inside)
		_assert("...and \"2x\" printed on the box", html.contains(">2x</div>"))
	_assert("the figure is built in a callout of its own", figure != null
		and figure.images.size() == 1)

	# The timeline steps through the same numbers the pages print.
	var printed: Dictionary = {}
	for entry: Booklet.Entry in _entries(maker):
		printed[entry.number] = true
	var bar := StepsBar.new()
	root.add_child(bar)
	await process_frame
	await bar.start(world, _library)
	var said: Dictionary = {}
	for _n: int in 40:
		var caption: String = bar._caption.text
		said[int(caption.get_slice(" ", 1))] = caption
		bar.step_forward()
	bar.stop()
	bar.queue_free()
	_assert("the timeline numbers its steps as the booklet does (%s against %s)" % [
		str(said.keys()), str(printed.keys())],
		said.keys().all(func(number: int) -> bool: return printed.has(number))
		and printed.keys().all(func(number: int) -> bool: return said.has(number)))
	var callout_caption: bool = said.values().any(func(caption: String) -> bool:
		return caption.contains("Window (2x), 1 of"))
	_assert("...and says when it is building the callout", callout_caption)


## The house: no callouts, but every step of a real model, and the
## inventory at the end.
func _house() -> void:
	var world: BrickWorld = _world_of(LdrModel.load_file("res://models/house.ldr"))
	var made: Array = await _make(world, "house")
	var maker: BookletMaker = made[0]
	var html: String = made[1]
	print("\n  the house, %d pieces" % world.brick_count())
	_pictures("house", maker)
	_parts_boxes("house", maker, html)
	var kinds: Array = maker.document.pages.map(func(page: Booklet.Page) -> String:
		return page.kind)
	_assert("a cover first, the finished model and then the parts last (%s … %s)" % [
		kinds[0], ", ".join(kinds.slice(-2))],
		kinds[0] == "cover" and kinds.has("finished")
		and kinds[-1] == "parts" and kinds.find("finished") < kinds.rfind("parts"))
	var listed: int = 0
	var pictured: bool = true
	var numbered: int = 0
	for lot: Booklet.Lot in maker.document.lots:
		listed += lot.count
		pictured = pictured and str(maker.document.parts.get(lot.key, "")).length() > 100
		numbered += 1 if not lot.element.is_empty() else 0
	_assert("the parts list has every piece (%d of %d), each with a picture" % [
		listed, world.brick_count()], listed == world.brick_count() and pictured)
	_assert("...and element numbers (%d of %d lots)" % [numbered,
		maker.document.lots.size()], numbered * 10 >= maker.document.lots.size() * 9)
	var order: Array = []
	for lot: Booklet.Lot in maker.document.lots:
		if order.is_empty() or order[-1] != lot.colour:
			order.append(lot.colour)
	var grouped: bool = true
	for colour: String in order:
		grouped = grouped and order.count(colour) == 1
	_assert("...grouped by colour (%s)" % ", ".join(order), grouped)
	var steps_per_page: Array = maker.document.pages.filter(func(page: Booklet.Page) -> bool:
		return page.kind == "steps").map(func(page: Booklet.Page) -> int:
			return page.entries.size())
	_assert("small steps share a page (%s)" % str(steps_per_page),
		steps_per_page.max() >= 2)


## A tall wall at the front, built first, and then plates on the floor
## against its back: from the front they cannot be seen at all.
func _turned() -> void:
	var world: BrickWorld = _wall_and_yard(20.0)
	var made: Array = await _make(world, "turned")
	var maker: BookletMaker = made[0]
	var html: String = made[1]
	print("\n  plates behind a wall")
	# The step that puts the plates in, wherever the plan has it: against the
	# wall they can go in once it stands a course or two high.
	var behind: Booklet.Entry = _entries(maker)[-1]
	for entry: Booklet.Entry in _entries(maker):
		if entry.lots.any(func(lot: Booklet.Lot) -> bool: return lot.part_id == "3020"):
			behind = entry
	_assert("the step behind the wall is drawn from the back, with the turn sign (step %d of %d)"
		% [behind.number, _entries(maker).size()],
		behind.turned and behind.from == BookletStudio.BACK
		and html.count("rx=\"1.6\" fill=\"#fff\"") >= 1)
	var note: Dictionary = _note_for(maker, "step %d" % behind.number)
	_assert("...where its plates are in sight (%s)" % str(note.get("new", Rect2())),
		(note.get("new", Rect2()) as Rect2).size.x > 10.0)


## The same plates a hand's width behind the wall, touching nothing built
## before them: a new thing, drawn on a stage of its own as a booklet draws a
## second vehicle (BookletMaker._find_apart), so seen from the front with no
## wall in the way. Drawn on the model, 7636's harvester began in the air
## over the hay bales.
func _apart() -> void:
	var world: BrickWorld = _wall_and_yard(-60.0)
	var made: Array = await _make(world, "apart")
	var maker: BookletMaker = made[0]
	print("\n  plates apart from a wall")
	var behind: Booklet.Entry = _entries(maker)[-1]
	_assert("the step that touches nothing built before is drawn on its own",
		maker._apart.has(behind))
	_assert("...from the front, not turned", not behind.turned
		and behind.from == BookletStudio.FRONT)
	var note: Dictionary = _note_for(maker, "step %d" % behind.number)
	_assert("...with its plates in sight (%s)" % str(note.get("new", Rect2())),
		(note.get("new", Rect2()) as Rect2).size.x > 10.0)
	var first: Booklet.Entry = _entries(maker)[0]
	_assert("...and the wall's own steps on the model", not maker._apart.has(first))


## Eight courses of wall at z 40 to 80, built first, then two plates on the
## floor whose middle is at [param yard_z]: 20 sets them against the wall's
## back, -60 a hand's width away.
func _wall_and_yard(yard_z: float) -> BrickWorld:
	var world := BrickWorld.new()
	world.library = _library
	root.add_child(world)
	# Named parts, the wall first: a region is finished before the next.
	for course: int in 8:
		for x: float in [-120.0, -40.0, 40.0, 120.0]:
			var id: int = world.add_brick("3001", 4, Transform3D(Basis.IDENTITY,
				Vector3(x, course * 24.0, 60.0)))
			world.get_brick(id).group = "wall"
	for x: float in [-40.0, 40.0]:
		var id: int = world.add_brick("3020", 2, Transform3D(Basis.IDENTITY,
			Vector3(x, 0.0, yard_z)))
		world.get_brick(id).group = "yard"
	return world


## The app's own tool bar, the studio frame's (studioshell, 12-07): Booklet
## sits among the making tools after Steps (the timeline), it opens the
## Booklet beside the model, and the Booklet's Print writes the booklet of
## what is on the baseplate to Downloads, where the desktop opens it (not
## here: open_when_written is off). This read the registry's old bar of
## pictures (Shell.toolbar) until reds9 (12-10): the frame makes that bar out
## of sight, so "the toolbar has it" failed on every run since, while its
## Instructions, pressed by a probe, still wrote the booklet.
func _the_button() -> void:
	print("\n  the tool bar's Booklet, and its Print")
	BookletMaker.open_when_written = false
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	var bar: Node = null
	var frame: Node = null
	for _n: int in 400:
		await process_frame
		bar = main.get("_bar")
		frame = main.get("_frame")
		if bar != null and frame != null and frame.get("tool_bar") != null \
				and main.get("_steps") != null \
				and (main.get("_world") as BrickWorld).brick_count() > 1:
			break
	var tool_bar: Node = frame.get("tool_bar") if frame != null else null
	var tools: Dictionary = tool_bar.call("controls_by_name") if tool_bar != null else {}
	var button: Button = tools.get("booklet")
	_assert("the tool bar has it", is_instance_valid(button) and button.is_visible_in_tree())
	if not is_instance_valid(button):
		main.queue_free()
		return
	var steps_tool: Button = tools.get("tool_timeline")
	_assert("...among the making tools after Steps (%s, then %s)" % [
		steps_tool.get_meta("words", "?") if steps_tool != null else "none", button.get_meta("words", "?")],
		steps_tool != null and steps_tool.is_visible_in_tree()
		and steps_tool.get_parent() == button.get_parent()
		and steps_tool.get_index() < button.get_index())
	var steps: StepsBar = main.get("_steps") as StepsBar
	button.pressed.emit()
	for _n: int in 600:
		await process_frame
		if steps.booklet_open():
			break
	_assert("pressed, it opens the Booklet", steps.booklet_open())
	var print_it: Button = steps.controls_by_name().get("booklet_print") as Button
	_assert("...with Print in it", is_instance_valid(print_it) and print_it.is_visible_in_tree())
	if not is_instance_valid(print_it):
		main.queue_free()
		return
	button = print_it
	# The example car, or whatever a first run puts on the baseplate.
	var title: String = (bar as ModelBar).model_name()
	# Into a folder of the probe's own (Download.folder), never the person's
	# Downloads: the probe deletes a booklet of this name before it writes,
	# so it would have taken a person's own booklet of that name with it.
	var folder: String = OS.get_user_data_dir().path_join("sessions/probe/downloads")
	DirAccess.make_dir_recursive_absolute(folder)
	Download.folder = folder
	var path: String = Download.downloads().path_join(title.to_snake_case() + "_instructions.html")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	button.pressed.emit()
	var said: String = ""
	for _n: int in 3000:
		await process_frame
		said = bar.get("_status").text
		if said.begins_with("Wrote ") or said.begins_with("Could not") \
				or said.begins_with("Nothing"):
			break
	var written: bool = FileAccess.file_exists(path)
	var html: String = FileAccess.get_file_as_string(path) if written else ""
	_assert("pressing it writes the booklet (%s)" % said,
		written and html.contains("section class=\"page steps\""))
	if written:
		DirAccess.remove_absolute(path)
	main.queue_free()
	await process_frame


## tests/fixtures/steps/gatehouse.mpd, which its author built in five steps,
## a base in two of its own and a window in three: the booklet's steps are
## those, the window in a callout "2x" in the step that puts it on with the
## white brick, and not the order Brickworks would have worked out.
func _authored() -> void:
	var ldr: LdrModel = LdrModel.load_file("res://tests/fixtures/steps/gatehouse.mpd")
	var world: BrickWorld = _world_of(ldr, true)
	var made: Array = await _make(world, "gatehouse")
	var maker: BookletMaker = made[0]
	print("\n  the gatehouse, in its author's steps")
	var numbers: Array = _entries(maker).map(func(entry: Booklet.Entry) -> int:
		return entry.number)
	_assert("the pages number the author's steps 1 to 6 — the base's two, then the model's "
		+ "four with parts of their own (%s)" % str(numbers), numbers == [1, 2, 3, 4, 5, 6])
	var parts: Array = _entries(maker).map(func(entry: Booklet.Entry) -> String:
		var named := PackedStringArray()
		for lot: Booklet.Lot in entry.lots:
			named.append("%s x%d" % [lot.part_id, lot.count])
		named.sort()
		return " ".join(named))
	_assert("each step's parts box is what the author put in it (%s)" % " | ".join(parts),
		parts == ["3001 x2", "3001 x2", "3003 x1", "3005 x1", "3004 x1 3005 x4 3024 x2", "3022 x1"])
	var callout: Booklet.Callout = null
	for entry: Booklet.Entry in _entries(maker):
		if entry.callout != null:
			callout = entry.callout
	_assert("the window is built on the side in its own three steps, 2x, in step 5 (%s)"
		% ("%s %dx, %d steps" % [callout.name, callout.times, callout.steps.size()]
			if callout != null else "no callout"), callout != null and callout.times == 2
		and callout.steps.size() == 3 and callout.name == "Window")
	var worked: Array = Instructions.plan(world, _library, {})
	_assert("...where the order worked out for it would be another (%d steps there, %d here)"
		% [worked.size(), Instructions.plan(world, _library, {}, {}, true).size()],
		worked.map(func(step: Instructions.Step) -> PackedInt64Array: return step.brick_ids)
		!= Instructions.plan(world, _library, {}, {}, true).map(
			func(step: Instructions.Step) -> PackedInt64Array: return step.brick_ids))


func _make(world: BrickWorld, name: String) -> Array:
	var maker := BookletMaker.new()
	maker.library = _library
	maker.px_per_mm = 2.5
	root.add_child(maker)
	var started: int = Time.get_ticks_msec()
	var html: String = await maker.make(world, {}, name.capitalize())
	var file := FileAccess.open("res://shots/booklet/%s.html" % name, FileAccess.WRITE)
	file.store_string(html)
	file.close()
	print("  (%s: %d pages in %.1f s, shots/booklet/%s.html)" % [name,
		maker.document.pages.size(), (Time.get_ticks_msec() - started) / 1000.0, name])
	return [maker, html]


## Every step's picture is of the model: drawn, the model filling the
## space the page gave it, the new parts all inside the picture.
func _pictures(what: String, maker: BookletMaker) -> void:
	var drawn: int = 0
	var framed: int = 0
	var inside: int = 0
	var steps: int = 0
	var worst: String = ""
	for note: Dictionary in maker.measured:
		if not str(note["what"]).begins_with("step ") or str(note["what"]).contains("box"):
			continue
		steps += 1
		drawn += 1 if note["drawn"] else 0
		var size := Vector2(note["size"])
		var model: Rect2 = note["model"]
		var free: Rect2 = note["free"]
		var rect: Rect2 = note["rect"]
		# The model's extent in the picture, in mm, against the room the
		# page gave it: it fills that room in one direction at least.
		var scale: float = size.x / rect.size.x
		var fill: float = maxf(model.size.x / scale / maxf(free.size.x, 1.0),
			model.size.y / scale / maxf(free.size.y, 1.0))
		if fill >= 0.75:
			framed += 1
		elif worst.is_empty():
			worst = "%s fills %d%%" % [note["what"], int(fill * 100.0)]
		var fresh: Rect2 = note["new"]
		if fresh.size.x > 0.0 and Rect2(Vector2.ONE, size - Vector2(2, 2)).encloses(fresh):
			inside += 1
	_assert("%s: every step has a picture (%d of %d)" % [what, drawn, steps],
		steps > 0 and drawn == steps)
	_assert("%s: every picture is framed on the model (%d of %d%s)" % [what, framed, steps,
		", " + worst if not worst.is_empty() else ""], framed == steps)
	_assert("%s: every step's new parts are in the picture (%d of %d)" % [what, inside, steps],
		inside == steps)
	# Where booklet_layout tells a session each step's new parts are, so it
	# can point an arrow at them: the picture draws them inside it. One drew
	# its arrow from the zoom alone, onto the seat beside the steering wheel.
	var told: int = 0
	var placed: int = 0
	var off: String = ""
	for note: Dictionary in maker.measured:
		if not str(note["what"]).begins_with("new parts of step "):
			continue
		told += 1
		var laid: Rect2 = note["laid"]
		var drawn_at: Rect2 = note["drawn"]
		if laid.grow(2.0).encloses(drawn_at):
			placed += 1
		elif off.is_empty():
			off = ", %s drawn at %s, said to be at %s" % [note["what"], drawn_at, laid]
	_assert("%s: each step's new parts are drawn where the layout says they are (%d of %d%s)"
		% [what, placed, told, off], told > 0 and placed == told)


## Every step has a parts box, a picture for each part in it, and its
## counts add up to what the step adds.
func _parts_boxes(what: String, maker: BookletMaker, html: String) -> void:
	var boxes: int = 0
	var short: String = ""
	var lots: int = 0
	var steps: int = 0
	for entry: Booklet.Entry in _entries(maker, true):
		steps += 1
		if entry.lots.is_empty():
			if short.is_empty():
				short = "step %d has none" % entry.number
			continue
		boxes += 1
		for lot: Booklet.Lot in entry.lots:
			lots += 1
			if str(maker.document.parts.get(lot.key, "")).length() < 100 and short.is_empty():
				short = "step %d's %s has no picture" % [entry.number, lot.name]
	_assert("%s: every step has a parts box with a picture of each part (%d of %d%s)"
		% [what, boxes, steps, ", " + short if not short.is_empty() else ""],
		boxes == steps and short.is_empty())
	var drawn: int = html.count("<i class=\"pt ")
	var inventory: int = maker.document.lots.size()
	_assert("%s: ...and each is on the page (%d part pictures for %d lots and %d listed)"
		% [what, drawn, lots, inventory], drawn == lots + inventory)


## A dish's dome and an inverted slope's slope face down, so their pictures
## in the parts boxes are drawn turned over; a round plate, a slope, a tile,
## a jumper, a seat and an upturned dish stay as they stand. Builders took
## 7140's black dish for a round plate on every run while its box drew its
## top (partsbox, 2026-11-05).
func _telling() -> void:
	var world: BrickWorld = _world_of(LdrModel.parse(_TELLING, "telling.ldr"))
	var made: Array = await _make(world, "telling")
	var maker: BookletMaker = made[0]
	print("\n  each part drawn from the side that tells it apart")
	var over: Vector3 = BookletMaker.part_views()[1]
	var turned := PackedStringArray()
	var tall: Dictionary = {}
	for lot: Booklet.Lot in maker.document.lots:
		if BookletMaker.telling_view(lot.part_id, _library.mesh_for(lot.part_id)) == over:
			turned.append(lot.part_id)
		tall[lot.part_id] = lot.size.y / maxf(lot.size.x, 0.1)
	turned.sort()
	_assert("the dish and the inverted slopes are turned over, and only they (%s)"
		% ", ".join(turned), turned == PackedStringArray(["2654a", "3665a", "3747a", "4871"]))
	_assert("...so the dish's picture is its flat profile, not a round plate's top "
		+ "(%.2f high to its width, the plate %.2f)" % [tall.get("2654a", 0.0),
		tall.get("4032a", 0.0)],
		float(tall.get("2654a", 1.0)) < float(tall.get("4032a", 0.0)) * 0.85)


## Every kind of LDraw ROTSTEP, drawn as its author wrote it: a roll (0 0
## 180 REL, 7140's cart turned over for the dishes under it) held for the
## step after it, ABS, ADD on it, END, and x 180 (turned over end to end,
## the same as y 180 with z 180); a sub-model's own roll in its callout.
## Until rotroll (2026-11-05) a turn was only a direction to look from: the
## roll was lost, and x 180 was a view from nearly straight above.
func _rotsteps() -> void:
	var ldr: LdrModel = LdrModel.parse(_ROTSTEPS, "rotsteps.mpd")
	var world: BrickWorld = _world_of(ldr, true)
	world.step_looks = BookletLooks.read(_ROTSTEPS, ldr._assembly_names(), ldr.main_key)
	var made: Array = await _make(world, "rotsteps")
	var maker: BookletMaker = made[0]
	print("\n  every kind of ROTSTEP")
	_pictures("rotsteps", maker)
	var steps: Array[Booklet.Entry] = _entries(maker)
	if steps.size() != 8:
		_assert("the author's eight steps (%d)" % steps.size(), false)
		return
	var front: Vector3 = BookletStudio.FRONT.normalized()
	var over: Basis = BookletMaker.OVER
	var tilted := Vector3(sin(PI / 4.0) * cos(PI / 6.0), sin(PI / 6.0), cos(PI / 4.0) * cos(PI / 6.0))
	var added := Vector3(sin(PI * 0.75) * cos(PI / 6.0), sin(PI / 6.0), cos(PI * 0.75) * cos(PI / 6.0))
	# [from, turned over, turn sign] for each step.
	var want: Array = [[front, false, false], [front, true, true], [front, true, false],
		[tilted, false, true], [added, false, true], [front, false, true],
		[BookletStudio.BACK.normalized(), true, true], [BookletStudio.BACK.normalized(), true, false]]
	var said := PackedStringArray()
	var right: int = 0
	for at: int in steps.size():
		var entry: Booklet.Entry = steps[at]
		var is_over: bool = entry.turn.is_equal_approx(over)
		var ok: bool = entry.from.normalized().distance_to(want[at][0]) < 0.01 \
			and is_over == want[at][1] and (is_over or entry.turn == Basis.IDENTITY) \
			and entry.turned == want[at][2]
		right += 1 if ok else 0
		said.append("%d%s%s%s" % [entry.number, " over" if is_over else "",
			" sign" if entry.turned else "", "" if ok else " WRONG from %s" % entry.from])
	_assert("REL 0 0 180 turns it over and holds; ABS; ADD on the ABS; END; 180 0 0 REL "
		+ "turns it over end to end, seen from behind, and holds (%d of 8 right: %s)"
		% [right, ", ".join(said)], right == 8)
	var callout: Booklet.Callout = steps[7].callout
	var rolled: bool = callout != null and callout.steps.size() == 2 \
		and callout.steps[0].turn == Basis.IDENTITY \
		and (callout.steps[1].turn * Vector3.UP).y < -0.99 and callout.steps[1].turned
	_assert("the wing's own roll turns its callout's second step over, with the sign (%s)"
		% ("%d steps" % callout.steps.size() if callout != null else "no callout"), rolled)


## A file with steps and no ROTSTEP, as the app writes its own: plates
## pressed up into a plate's underside are drawn turned over, and the brick
## put on top after them the right way up, each with the turn sign. What
## each part's stud joints face says which way it goes on (BookletMaker
## _turn_over), as a LEGO® booklet turns the model for parts underneath.
func _from_below() -> void:
	var ldr: LdrModel = LdrModel.parse(_FROM_BELOW, "from_below.ldr")
	var world: BrickWorld = _world_of(ldr, true)
	var made: Array = await _make(world, "from_below")
	var maker: BookletMaker = made[0]
	print("\n  parts going on from below, in a file with no ROTSTEP")
	var steps: Array[Booklet.Entry] = _entries(maker)
	var said: Array = steps.map(func(entry: Booklet.Entry) -> String:
		return "%d%s%s" % [entry.number, " over" if entry.turn.is_equal_approx(BookletMaker.OVER)
			else "" if entry.turn == Basis.IDENTITY else " rolled",
			" sign" if entry.turned else ""])
	_assert("the plates under it turned over, the brick on top the right way up (%s)"
		% ", ".join(said), said == ["1", "2 over sign", "3 sign"])
	var layout: String = BookletLooks.layout_said(world, maker.document.pages, 1)
	_assert("...and booklet_layout says so to a session",
		layout.contains("drawn turned over, its parts going on from below"))


## Every step entry, main and (with [param callouts]) a callout's own.
func _entries(maker: BookletMaker, callouts: bool = false) -> Array[Booklet.Entry]:
	var out: Array[Booklet.Entry] = []
	for page: Booklet.Page in maker.document.pages:
		for entry: Booklet.Entry in page.entries:
			if entry.in_callout and not callouts:
				continue
			out.append(entry)
	return out


func _note_for(maker: BookletMaker, what: String) -> Dictionary:
	for note: Dictionary in maker.measured:
		if note["what"] == what:
			return note
	return {}


## The model in a world of its own; with [param steps], in the file's
## steps, as ModelStore.open_text keeps an author's.
func _world_of(ldr: LdrModel, steps: bool = false) -> BrickWorld:
	var world := BrickWorld.new()
	world.library = _library
	root.add_child(world)
	for piece: LdrModel.Placement in ldr.flatten(_library.parts):
		var id: String = piece.part_id.to_lower().trim_suffix(".dat")
		if _library.mesh_for(id) == null:
			continue
		var brick_id: int = world.add_brick(id, piece.color_code, piece.transform)
		world.get_brick(brick_id).group = piece.group
		world.get_brick(brick_id).unit = piece.unit
		if steps:
			world.get_brick(brick_id).step = piece.step
	if steps:
		world.unit_steps = ldr.unit_steps.duplicate()
	return world


func _assert(what: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


## Look-alikes side by side on the ground: a black dish and a black round
## plate, inverted slopes and a slope, a tile, a jumper, a seat and an
## upturned dish.
const _TELLING := """0 Telling parts
1 0 0 -8 0 1 0 0 0 1 0 0 0 1 2654a.dat
1 0 80 -8 0 1 0 0 0 1 0 0 0 1 4032a.dat
1 0 160 -24 0 1 0 0 0 1 0 0 0 1 3665a.dat
1 7 240 -24 0 1 0 0 0 1 0 0 0 1 3747a.dat
1 8 320 -24 0 1 0 0 0 1 0 0 0 1 4871.dat
1 4 0 -24 80 1 0 0 0 1 0 0 0 1 3039.dat
1 0 80 -8 80 1 0 0 0 1 0 0 0 1 2431.dat
1 15 160 -8 80 1 0 0 0 1 0 0 0 1 3794a.dat
1 1 240 -8 80 1 0 0 0 1 0 0 0 1 4079.dat
1 7 320 -8 80 1 0 0 0 1 0 0 0 1 4740.dat
"""


const _SHED := """0 FILE shed.ldr
0 Shed
1 16 0 0 0 1 0 0 0 1 0 0 0 1 walls.ldr
1 16 0 0 0 1 0 0 0 1 0 0 0 1 figure.ldr
0 NOFILE
0 FILE walls.ldr
0 Walls
1 15 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
1 15 0 -24 -50 1 0 0 0 1 0 0 0 1 3009.dat
1 15 0 -48 -50 1 0 0 0 1 0 0 0 1 3009.dat
1 15 0 -24 50 1 0 0 0 1 0 0 0 1 3004.dat
1 15 0 -48 50 1 0 0 0 1 0 0 0 1 3004.dat
1 4 -40 -24 50 1 0 0 0 1 0 0 0 1 window.ldr
1 4 40 -24 50 1 0 0 0 1 0 0 0 1 window.ldr
0 NOFILE
0 FILE window.ldr
0 Window
1 16 0 0 0 1 0 0 0 1 0 0 0 1 3004.dat
1 16 0 -24 0 1 0 0 0 1 0 0 0 1 3004.dat
0 NOFILE
0 FILE figure.ldr
0 Saruman
1 15 0 -28 1.25 1 0 0 0 1 0 0 0 1 3816c.dat
1 15 0 -28 1.25 1 0 0 0 1 0 0 0 1 3817c.dat
1 15 0 -40 1.25 1 0 0 0 1 0 0 0 1 3815b.dat
1 14 23.69 -45.226 -8.648 0.985 0.12 -0.12 -0.17 0.696 -0.696 0 0.707 0.707 3820.dat
1 14 -23.69 -45.226 -8.648 0.985 -0.12 0.12 0.17 0.696 -0.696 0 0.707 0.707 3820.dat
1 15 -15.552 -63 1.25 0.985 -0.17 0 0.17 0.985 0 0 0 1 3818.dat
1 15 15.552 -63 1.25 0.985 0.17 0 -0.17 0.985 0 0 0 1 3819.dat
1 15 0 -72 1.25 1 0 0 0 1 0 0 0 1 973.dat
1 14 0 -96 1.25 1 0 0 0 1 0 0 0 1 3626c.dat
0 NOFILE
"""


## A 2x4 plate, then a turn of every kind (BookletLooks.read): plates under
## it, plates on top, and two wings that roll themselves over.
const _ROTSTEPS := """0 FILE rotsteps.mpd
0 Rotsteps
1 4 0 0 0 1 0 0 0 1 0 0 0 1 3020.dat
0 ROTSTEP 0 0 180 REL
1 14 -20 8 0 1 0 0 0 1 0 0 0 1 3022.dat
0 STEP
1 14 20 8 0 1 0 0 0 1 0 0 0 1 3022.dat
0 ROTSTEP 30 45 0 ABS
1 1 -20 -8 -10 1 0 0 0 1 0 0 0 1 3023.dat
0 ROTSTEP 0 90 0 ADD
1 1 20 -8 -10 1 0 0 0 1 0 0 0 1 3023.dat
0 ROTSTEP END
1 1 -20 -8 10 1 0 0 0 1 0 0 0 1 3023.dat
0 ROTSTEP 180 0 0 REL
1 1 20 -8 10 1 0 0 0 1 0 0 0 1 3023.dat
0 STEP
1 16 -20 -24 -10 1 0 0 0 1 0 0 0 1 wing.ldr
1 16 20 -24 10 1 0 0 0 1 0 0 0 1 wing.ldr
0 STEP
0 NOFILE
0 FILE wing.ldr
0 Wing
1 2 0 0 0 1 0 0 0 1 0 0 0 1 3023.dat
0 ROTSTEP 0 0 180 REL
1 2 -10 8 0 1 0 0 0 1 0 0 0 1 3024.dat
0 STEP
0 NOFILE
"""


## A 2x4 plate, two 2x2 plates pressed up under it, a 2x4 brick on top.
const _FROM_BELOW := """0 From below
1 4 0 0 0 1 0 0 0 1 0 0 0 1 3020.dat
0 STEP
1 14 -20 8 0 1 0 0 0 1 0 0 0 1 3022.dat
1 14 20 8 0 1 0 0 0 1 0 0 0 1 3022.dat
0 STEP
1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
"""
