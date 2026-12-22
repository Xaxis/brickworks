## The window's side of sections (Sections): Suggest sections, a section
## broken out and put back, the exploded view, and a section evaluated on
## its own. The model tree (Outliner) shows the suggestions and their
## buttons; these are the commands behind them and the menus' items.
##
## All of it is the CAD's: none of it asks the assistant anything, and it
## is all there with the assistant switched off. The build check a section
## is put through alone is the one Brick Art and check_design use.
class_name SectionsUi
extends Node

## How long the exploded view takes to come apart or go back together.
const EXPLODE_SECONDS := 0.6

var shell: Shell
var sections: Sections

## The exploded view: each part's shift, all the way apart; how far apart
## it is now (0 together, 1 apart) and where it is going.
var _shifts: Dictionary = {}
var _share: float = 0.0
var _goal: float = 0.0
var _revision: int = -1
var _apart_count: int = 0
## What the view last drew apart: the world's own set of parts drawn moved
## (BrickWorld.drawn_ids) as it was left, and how far apart (eased). A pick
## is moved by the shifts only while the world still draws exactly that
## (pick_drawn). Simple draws every part where it stands (set_aside) and a
## drag draws its own; with the shifts still set, a tap after Full's exploded
## view picked the part drawn where its section would have been, or none:
## 0 of 5 right (simplereview5 F1).
var _drawn: Dictionary = {}
var _drawn_eased: float = 0.0

## The last section evaluated, for the page and a session.
var last_evaluation: Dictionary = {}
## A section's report while it is up (_open_dialog); null otherwise.
var _dialog: BwDialog
## What the report up says (report_text).
var _words: String = ""
var _evaluated: PackedInt64Array = PackedInt64Array()
var _evaluated_name: String = ""


func _ready() -> void:
	set_process(false)
	if shell != null and shell.world != null:
		shell.world.cleared.connect(_model_replaced)


## Another model on the baseplate (BrickWorld.cleared): the exploded view
## was of the one before, so it is over, and nothing of it is put back. Left
## on, the view stayed "exploded" over the next model, and bringing it
## together framed the last model's view and went back into its sub-assembly.
func _model_replaced() -> void:
	_goal = 0.0
	_share = 0.0
	_shifts.clear()
	_drawn = {}
	_entered_was = null
	_view_was = []
	set_process(false)


# -- suggesting -----------------------------------------------------------------


## Suggest sections for the model (or the sub-assembly being edited), shown
## in the model tree. What the status bar says. [param made], where given,
## is filled with this ask's own suggestion: none where it was let go for a
## newer ask (Sections._asked), whose list [member Sections.suggested] is
## then, so a caller reads its own, not another's.
func suggest(made: Array = []) -> String:
	# Said and counted, with Cancel: a big model is read on a worker.
	var job: Working.Job = Working.begin("Suggesting sections…", Sections.PHASES, true)
	await job.shown()
	made.assign(await sections.suggest(job))
	var ending: int = Time.get_ticks_usec()
	job.end()
	if shell.outliner != null and not shell.outliner.is_open():
		shell.outliner.set_open(true)
	sections._lap("said", ending)
	var said: String
	if made.is_empty():
		# Every suggestion that gives none says why, but one let go: the why
		# then is the newer ask's, still being worked out.
		said = sections.why_none if not sections.why_none.is_empty() else Sections.LET_GO
	else:
		said = "%d sections suggested, in the model tree: accept, rename, merge or split them" \
			% made.size()
	shell.bar.say(said)
	return said


## Make the suggestions (all, or [param numbers]) sub-assemblies: one undo.
func accept(numbers: Array = []) -> String:
	var made: PackedStringArray = sections.accept(numbers)
	if made.is_empty():
		return "nothing to accept"
	shell.verbs.edited.call()
	var said: String = Language.count(made.size(), "made %d section: %s", "made %d sections: %s") % [
		made.size(), ", ".join(Array(made).map(func(path: String) -> String: return Assemblies.label(path)))]
	shell.bar.say(said)
	return said


# -- which section --------------------------------------------------------------


## The section the window's commands act on: the selected sub-assembly, or
## the one directly inside the level being edited that the selection is in.
func target() -> String:
	return shell.section_target()


func can_target() -> bool:
	return not target().is_empty()


# -- breaking out -------------------------------------------------------------------


## Break the chosen section out, or put it back when it is out.
func break_out_or_back(path: String = "") -> String:
	if path.is_empty():
		path = target()
	if path.is_empty():
		var said_none: String = ("select a section (a sub-assembly) to break out"
			if world_out().is_empty() else _put_back_all())
		shell.bar.say(said_none)
		return said_none
	_close_explode()
	var done: Dictionary
	if not sections.out_record(path).is_empty():
		done = sections.put_back(path)
	else:
		done = sections.break_out(path)
	if bool(done.get("ok", false)):
		shell.verbs.edited.call()
		_select(path)
		if done.has("bounds"):
			shell.camera.frame(done["bounds"] as AABB, 1.3)
		else:
			shell.camera.frame(shell.app.call("_built_bounds") as AABB, 1.15)
	shell.bar.say(str(done["words"]))
	return str(done["words"])


func put_back_all() -> String:
	var said: String = _put_back_all()
	shell.bar.say(said)
	return said


## Every section out put back, and what kept one out said: with each
## refused this said "nothing is broken out", over MCP too, and a section
## it could not put back was left out without a word (sectgap4).
func _put_back_all() -> String:
	var names := PackedStringArray()
	var refused := PackedStringArray()
	for path: String in world_out().keys():
		var done: Dictionary = sections.put_back(path)
		if bool(done.get("ok", false)):
			names.append(Assemblies.label(path))
			# Each its own step, followed as it is made: the follow reads the
			# newest step only (ModelStore.looks_follow_edit).
			shell.verbs.edited.call()
		else:
			refused.append(str(done.get("words", "")))
	if names.is_empty() and refused.is_empty():
		return "nothing is broken out"
	var said := PackedStringArray()
	if not names.is_empty():
		shell.camera.frame(shell.app.call("_built_bounds") as AABB, 1.15)
		said.append("put back %s" % ", ".join(names))
	if not refused.is_empty():
		# The first refusal's own words, which say what to do; the rest
		# counted, as a refusal names no more than it must.
		said.append(refused[0])
		if refused.size() > 1:
			said.append("%d more sections still out" % (refused.size() - 1))
	return "; ".join(said)


func world_out() -> Dictionary:
	return shell.world.broken_out


func _select(path: String) -> void:
	var builder: Builder = shell.builder
	if Assemblies.parent_of(path) != shell.assemblies.entered:
		shell.assemblies.enter(Assemblies.parent_of(path))
	builder.selection.clear()
	for brick_id: int in shell.assemblies.ids_under(path):
		builder.selection[brick_id] = true
	builder.selection_changed.emit(builder.selection.size())


# -- the exploded view ----------------------------------------------------------------


func is_exploded() -> bool:
	return _goal > 0.0 or _share > 0.0


## Every section apart, animated, or back together.
func toggle_explode() -> String:
	if is_exploded():
		_goal = 0.0
		set_process(true)
		shell.bar.say("Back together")
		return "back together"
	var groups: Array = sections.explode_groups()
	if groups.size() < 2:
		var none: String = "no sections to take apart: make sub-assemblies, or Suggest sections first"
		shell.bar.say(none)
		return none
	var apart: Dictionary = sections.exploded(1.0, groups)
	_shifts.clear()
	for brick_id: int in apart:
		var brick: BrickWorld.Brick = shell.world.get_brick(brick_id)
		if brick != null:
			_shifts[brick_id] = (apart[brick_id] as Transform3D).origin - brick.transform.origin
	_apart_count = groups.size()
	_revision = shell.world.revision
	_goal = 1.0
	set_process(true)
	_frame_apart(apart)
	# A click chooses a section: the level they are in edited, as the
	# Corvette's are inside its one sub-model, where a click took all of it.
	var at: String = sections._level()
	if at != shell.assemblies.entered and Assemblies.within(at, shell.assemblies.entered):
		_entered_was = shell.assemblies.entered
		shell.assemblies.enter(at)
	var said: String = "%d sections apart — click one to choose it; the model is as it was. " \
		% groups.size() + Keymap.filled("{explode|puts them back together}")
	shell.bar.say(said)
	return said


## At once, with nothing drawn apart: the model changed under it.
func _close_explode() -> void:
	if not is_exploded():
		return
	_goal = 0.0
	_share = 0.0
	_shifts.clear()
	shell.world.set_drawn({})
	set_process(false)
	_frame_back()


## Where the view was before it was framed on the sections apart:
## [focus, distance, size]; [] when it was not.
var _view_was: Array = []


## The view framed on everything as it is drawn apart: lifted, Sungnyemun's
## roof went off the top of the window.
func _frame_apart(apart: Dictionary) -> void:
	var camera: CadCamera = shell.camera
	if camera == null:
		return
	var box := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in shell.world.bricks():
		if shell.store.scenery.has(brick.id):
			continue
		var info: PartLibrary.PartInfo = shell.library.parts.get(brick.part_id)
		if info == null:
			continue
		var at: Transform3D = apart.get(brick.id, brick.transform)
		var drawn: AABB = at * info.bounds
		box = drawn if first else box.merge(drawn)
		first = false
	if first:
		return
	if _view_was.is_empty():
		_view_was = [camera._target_focus, camera._target_distance, camera.size]
	camera.frame(box, 1.15)


## The level edited before the sections were drawn apart, or null.
var _entered_was: Variant = null


## And back to where it was, once together again.
func _frame_back() -> void:
	if _entered_was != null:
		shell.assemblies.leave_to(str(_entered_was))
		_entered_was = null
	var camera: CadCamera = shell.camera
	if camera == null or _view_was.is_empty():
		return
	camera._target_focus = _view_was[0]
	camera._target_distance = _view_was[1]
	camera.size = _view_was[2]
	_view_was = []


## The part drawn under a ray while the sections are drawn apart, or -1 when
## they are not: what a click picks (EditVerbs.brick_at), so a section is
## chosen where it is seen. The lattice asked once for each way the sections
## were moved, the ray moved back by it; the nearest part moved that way
## wins. Drawn apart is what the world draws, not what the view would draw:
## set aside for Simple, or drawn over by a drag, nothing is moved.
func pick_drawn(origin: Vector3, normal: Vector3) -> int:
	var drawn: Dictionary = shell.world.drawn_ids()
	if _shifts.is_empty() or drawn.is_empty() or not is_same(drawn, _drawn):
		return -1
	var eased: float = _drawn_eased
	var by_shift: Dictionary = {Vector3.ZERO: true}
	for brick_id: int in _shifts:
		by_shift[_shifts[brick_id]] = true
	var best: int = 0
	var nearest: float = INF
	for shift: Vector3 in by_shift:
		var hit: BrickLattice.Hit = shell.builder.lattice.raycast(origin - shift * eased, normal)
		if not hit.is_valid() or hit.distance >= nearest:
			continue
		var moved: Vector3 = _shifts.get(hit.brick_id, Vector3.ZERO)
		if moved.is_equal_approx(shift):
			nearest = hit.distance
			best = hit.brick_id
	return best


## Where the section at [param path] is drawn: its box, apart when the view
## is apart. For the page (sections_flow) and a probe to point at.
func drawn_bounds(path: String) -> AABB:
	var box := AABB()
	var first: bool = true
	for brick_id: int in shell.assemblies.ids_under(path):
		var brick: BrickWorld.Brick = shell.world.get_brick(brick_id)
		var info: PartLibrary.PartInfo = shell.library.parts.get(brick.part_id) \
			if brick != null else null
		if info == null:
			continue
		var drawn: AABB = shell.world.drawn_at(brick) * info.bounds
		box = drawn if first else box.merge(drawn)
		first = false
	return box


func _process(delta: float) -> void:
	if _revision != shell.world.revision and is_exploded():
		_close_explode()
		return
	var was: float = _share
	_share = move_toward(_share, _goal, delta / EXPLODE_SECONDS)
	if is_equal_approx(was, _share) and _share == _goal:
		set_process(false)
		return
	if _share <= 0.0:
		shell.world.set_drawn({})
		_shifts.clear()
		set_process(false)
		_frame_back()
		return
	_draw_apart()
	if _share >= 1.0 and _goal >= 1.0:
		set_process(false)


## Every section drawn as far apart as it has come.
func _draw_apart() -> void:
	# Eased: quick away, slow to settle.
	var eased: float = 1.0 - pow(1.0 - _share, 3.0)
	var placed: Dictionary = {}
	for brick_id: int in _shifts:
		var brick: BrickWorld.Brick = shell.world.get_brick(brick_id)
		if brick != null:
			placed[brick_id] = brick.transform.translated((_shifts[brick_id] as Vector3) * eased)
	shell.world.set_drawn(placed)
	_drawn = shell.world.drawn_ids()
	_drawn_eased = eased


## Simple's controls are up (SimpleLayer): every section drawn where it
## stands, as Simple shows the whole model as it is (a brick put on a part
## drawn apart went down where the part is, not where it was seen), and a
## tap picks the part where it stands (pick_drawn reads what is drawn); back
## in Full, drawn apart as it was, or, the model changed meanwhile, together,
## as any change brings it together.
func set_aside(on: bool) -> void:
	if not is_exploded():
		return
	if on:
		set_process(false)
		shell.world.set_drawn({})
	elif _revision != shell.world.revision:
		_close_explode()
	else:
		_draw_apart()
		set_process(_share != _goal)


## Straight to apart or together, unanimated: what a probe draws.
func explode_now(apart: bool) -> void:
	if not apart:
		_goal = 0.0
		_share = 0.0
		_shifts.clear()
		shell.world.set_drawn({})
		set_process(false)
		_frame_back()
		return
	if not is_exploded():
		toggle_explode()
	_share = _goal
	if is_exploded():
		_draw_apart()
		set_process(false)


# -- evaluating -------------------------------------------------------------------------


## A section's numbers: the sub-assembly at [param path], or suggestion
## [param number]. The build check is run on it alone where the app has one.
func evaluate(path: String = "", number: int = 0) -> Dictionary:
	var ids := PackedInt64Array()
	var name: String = ""
	if number > 0:
		for made: Sections.Suggestion in sections.suggested:
			if made.number == number:
				ids = made.ids
				name = made.name
	else:
		if path.is_empty():
			path = target()
		if not path.is_empty():
			ids = shell.assemblies.ids_under(path)
			name = Assemblies.label(path)
	if ids.is_empty():
		return {}
	var job: Working.Job = Working.begin("Evaluating %s…" % name)
	await job.shown()
	var made: Dictionary = sections.evaluate(ids, name)
	made["path"] = path
	made["number"] = number
	# The build check, on it alone: the one check_design and Brick Art use.
	var assistant: Node = shell.app.get("_assistant")
	if assistant != null and int(made.get("parts", 0)) > 0:
		var model: RefCounted = assistant._model_from_world()
		var own: Dictionary = {}
		for brick_id: int in ids:
			own[brick_id] = true
		# Of the model's own type (Assistant.Placement), emptied.
		var kept: Array = model.placements.duplicate()
		kept.clear()
		for placement: RefCounted in model.placements:
			if own.has(placement.id):
				kept.append(placement)
		model.placements = kept
		var report: Dictionary = await assistant._checked(model, true)
		made["check"] = str(report.get("summary", ""))
		made["check_pieces"] = int(report.get("pieces", made["pieces"]))
		made["check_ok"] = bool(report.get("ok", false))
	job.end()
	last_evaluation = made
	_evaluated = ids
	_evaluated_name = name
	return made


## Evaluate the chosen section and show what it came to.
func show_evaluation(path: String = "", number: int = 0) -> void:
	var made: Dictionary = await evaluate(path, number)
	if made.is_empty():
		shell.bar.say("Select a section (a sub-assembly), or a suggested one, to evaluate")
		return
	_open_dialog(made)
	shell.bar.say("%s: %d parts, %s" % [str(made["name"]), int(made["parts"]),
		str(made["weight"])])


## What the section came to, in words, with what can be made of it: it
## only shows, so it has no answers, only its × (and Escape); its three
## acts are a row of its own under the words.
func _open_dialog(made: Dictionary) -> void:
	if _dialog != null:
		_dialog.close(BwDialog.Result.DISMISSED)
	var title: String = "Section: %s" % str(made["name"])
	_words = Sections.evaluation_words(made)
	# In a row; stacked on a phone, where the three are wider than it: in a
	# sheet, asked in its points as the dialog asks (the window's own units,
	# 735 across a 390-point phone's browser, read a phone as wide).
	var narrow: bool = BwDialog.sheet_for(self)
	var row: BoxContainer = VBoxContainer.new() if narrow else HBoxContainer.new()
	row.theme_type_variation = &"ButtonStack" if narrow else &"ButtonRow"
	var dialog: BwDialog
	if narrow:
		# On a phone its words and the three in one column that scrolls whole,
		# under its title: a phone on its side at 150% has 260 points of
		# height, and the sheet stood 350 tall, its × above the window
		# (stepsheet_probe, sheetsibs).
		var column := VBoxContainer.new()
		column.theme_type_variation = &"DialogColumn"
		column.set_meta(&"scrolls_whole", true)
		var said := Label.new()
		said.theme_type_variation = &"DialogBody"
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.text = _words
		column.add_child(said)
		column.add_child(row)
		dialog = BwDialog.panel(self, title, column, 500.0)
		dialog.kept = false
		dialog.close_on_outside = true
	else:
		dialog = BwDialog.create(self, title, _words, "")
		dialog.width = 500.0
		dialog.body().add_child(row)
	_dialog = dialog
	var parts_list: Callable = func() -> void:
		shell.bar.say(await write_list("parts", true))
	var wanted_list: Callable = func() -> void:
		shell.bar.say(await write_list("bricklink", true))
	var its_booklet: Callable = func() -> void:
		dialog.close(BwDialog.Result.DISMISSED)
		await booklet()
	for button: Array in [["Parts list", "section_parts_list", parts_list],
			["BrickLink wanted list", "section_bricklink", wanted_list],
			["Its booklet", "section_booklet", its_booklet]]:
		var pressed := Button.new()
		pressed.text = str(button[0])
		pressed.name = str(button[1])
		pressed.theme_type_variation = &"SecondaryButton"
		pressed.pressed.connect(button[2])
		row.add_child(pressed)
	await dialog.ask()
	if _dialog == dialog:
		_dialog = null


## Its words while it is up, for a probe: "" when it is not.
func report_text() -> String:
	return _words if _dialog != null else ""


func is_showing() -> bool:
	return _dialog != null and _dialog.visible


## Everything of the model but the section last evaluated, and the baseplate.
func _rest() -> Dictionary:
	var own: Dictionary = {}
	for brick_id: int in _evaluated:
		own[brick_id] = true
	var rest: Dictionary = shell.store.scenery.duplicate()
	for brick: BrickWorld.Brick in shell.world.bricks():
		if not own.has(brick.id):
			rest[brick.id] = true
	return rest


## The section's parts list ("parts") or BrickLink wanted list
## ("bricklink"), written where Export writes: where the person chooses on
## the desktop when [param asking] (SaveTo); "" when they cancel.
func write_list(kind: String, asking: bool = false) -> String:
	if _evaluated.is_empty():
		return "evaluate a section first"
	var stock: Inventory = Inventory.of(shell.world, shell.library, _rest())
	if stock.lots.is_empty():
		return "nothing to list"
	# Export, made here if nothing has made it yet (Later): a section's list
	# is not worth its compile in the first use of Suggest.
	var exports: Node = shell.app.get("_exports")
	var to: String = await exports._where(SubmodelFile.titled(shell.bar.model_name() + " " + _evaluated_name,
		"_bricklink.xml" if kind == "bricklink" else "_parts.txt"), asking)
	if to.is_empty():
		return ""
	if kind == "bricklink":
		var made: Dictionary = ShopLists.bricklink_xml(stock, shell.library)
		var given: String = exports._give(str(made["text"]), to.get_file(), "application/xml",
			to.get_base_dir())
		if Download.handed(given):
			if not ShopLists.stand_in_words(made).is_empty():
				given += " — " + ShopLists.stand_in_words(made)
		return given
	return exports._give(stock.to_text(_evaluated_name), to.get_file(), "text/plain",
		to.get_base_dir())


## The section's own booklet: its steps, built on its own.
func booklet(to: String = "") -> String:
	if _evaluated.is_empty():
		return "evaluate a section first"
	if shell.app.call("_booklet_busy"):
		return "already drawing a booklet"
	if OS.has_feature("web") and to.is_empty():
		BookletTab.open()
	return await shell.app.call("_export_booklet", to, null, _rest(),
		"%s - %s" % [shell.bar.model_name(), _evaluated_name])


# -- for the page -------------------------------------------------------------------


## What a browser check reads (window.brickworksState.sections).
func page_state() -> Dictionary:
	var suggested: Array = []
	for made: Sections.Suggestion in sections.suggested:
		suggested.append(made.to_dict())
	var out: Dictionary = {}
	for path: String in shell.world.broken_out:
		out[path] = [((shell.world.broken_out[path] as Dictionary)["offset"] as Vector3).x,
			((shell.world.broken_out[path] as Dictionary)["offset"] as Vector3).y,
			((shell.world.broken_out[path] as Dictionary)["offset"] as Vector3).z]
	var evaluated: Dictionary = {}
	for key: String in ["name", "parts", "lots", "grams", "pieces", "check_pieces", "stands",
			"steps", "joins", "check"]:
		if last_evaluation.has(key):
			evaluated[key] = last_evaluation[key]
	return {"suggested": suggested, "why_none": sections.why_none, "out": out,
		"exploded": snappedf(_share, 0.01), "apart": _apart_count if is_exploded() else 0,
		"evaluated": evaluated, "report_open": is_showing(), "pose": pose(),
		"laps": sections.laps}


## Where every part stands, in short: the same string for the same places
## to the bit, so a browser check can tell a section put back from one not.
func pose() -> String:
	if _pose_at == shell.world.revision and not _pose.is_empty():
		return _pose
	var all := PackedStringArray()
	for brick: BrickWorld.Brick in shell.world.bricks():
		all.append("%d:%s" % [brick.id, var_to_str(brick.transform)])
	all.sort()
	_pose = "|".join(all).sha256_text().substr(0, 16)
	_pose_at = shell.world.revision
	return _pose


var _pose: String = ""
var _pose_at: int = -1
