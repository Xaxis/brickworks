## The app's finish of a design's plain faces (FacesFinish) run on models
## already made, as the app runs it at a design's last save: each opened as
## the design standing, every part its own, finished, and measured before and
## after. For the bench (a finished arm judged against the designs it was laid
## on) and for the measures of what it does: on designs, and on real sets,
## where it should find little to do.
##
##   godot --headless --path . --script src/dev/faces_finish_run.gd -- LIST
##
## LIST has one model a line, tab-separated: the model's file, what it was
## asked for (the brief), the finished file to write ("-" for none) and the
## measures' JSON file. Each JSON says: parts before and after; what the
## finish laid, by kind; seen plain before and after (Style.faces); joints
## past their working load, parts loose or colliding and pieces before and
## after (the exact check, weighed); how far the outline moved, in each view
## the farthest cell by LDU and the cells moved past a plate; why what it
## found was not laid; and the seconds it took.
extends SceneTree


## The loop with the request taken out. Everything else is the real one.
class Offline extends Assistant:
	func _send() -> void:
		pass


var library: PartLibrary


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() or not FileAccess.file_exists(args[0]):
		print("usage: ... -- LIST (one model a line: file, brief, finished file, json)")
		quit(2)
		return
	Assistant.design_parts = 1
	library = PartLibrary.new()
	if not library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var lines: PackedStringArray = FileAccess.get_file_as_string(args[0]).split("\n", false)
	var done: int = 0
	for line: String in lines:
		var cols: PackedStringArray = line.split("\t")
		if cols.size() < 4:
			continue
		var measured: Dictionary = await _finish_one(cols[0], cols[1], cols[2])
		var out := FileAccess.open(cols[3], FileAccess.WRITE)
		if out != null:
			out.store_string(JSON.stringify(measured, " ", false))
			out.close()
		done += 1
		print("finished %d of %d: %s %s" % [done, lines.size(), cols[0].get_file(),
			str(measured.get("said", measured.get("error", ""))).substr(0, 300)])
	print("faces_finish_run: %d models" % done)
	quit(0)


## One model opened as a design from outside, finished and measured.
func _finish_one(path: String, brief: String, finished: String) -> Dictionary:
	var world := BrickWorld.new()
	world.library = library
	root.add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = library
	root.add_child(builder)
	var store := ModelStore.new()
	store.world = world
	store.builder = builder
	store.library = library
	store.keeps = false
	var assistant := Offline.new()
	assistant.library = library
	assistant.world = world
	assistant.builder = builder
	root.add_child(assistant)
	await process_frame
	var out: Dictionary = {"model": path, "brief": brief}
	if store.open(ProjectSettings.globalize_path(path)) <= 0:
		out["error"] = "could not open"
		_free([assistant, builder, world])
		return out
	assistant.scenery = store.scenery
	# The design standing, from outside: every part of it its own, as a
	# design's are (Placement.mine), the subject the brief it was asked for.
	var own := PackedInt64Array()
	for brick: BrickWorld.Brick in world.bricks():
		if not store.scenery.has(brick.id):
			own.append(brick.id)
	assistant._placed_ids = own
	assistant._begin_subject(brief)
	assistant._outside_designed = true
	assistant._outside_standing = true
	var started: int = Time.get_ticks_msec()
	var model: Assistant.Model = assistant._model_from_world()
	var before: Dictionary = await _measures(assistant, model)
	var outline_before := FacesFinish.Outline.new(assistant, model)
	var finish: FacesFinish = assistant.faces_finish()
	var finishing: int = Time.get_ticks_msec()
	var last: Dictionary = await finish.run(Builder.carry())
	out["finish_seconds"] = (Time.get_ticks_msec() - finishing) / 1000.0
	out["family"] = str(last.get("family", ""))
	out["ms"] = last.get("ms", {})
	var after_model: Assistant.Model = assistant._model_from_world()
	var after: Dictionary = await _measures(assistant, after_model)
	var outline_after := FacesFinish.Outline.new(assistant, after_model)
	out["before"] = before
	out["after"] = after
	out["outline"] = _moved(outline_before, outline_after)
	out["laid"] = int(last.get("laid", 0))
	out["parts_put"] = int(last.get("parts", 0))
	out["parts_taken"] = int(last.get("taken", 0))
	out["kinds"] = last.get("kinds", {})
	out["left"] = Array(last.get("left", PackedStringArray()))
	out["back"] = Array(last.get("back", PackedStringArray()))
	out["band"] = float(last.get("band", -1.0))
	out["said"] = finish.said()
	out["seconds"] = (Time.get_ticks_msec() - started) / 1000.0
	if finished != "-" and not finished.is_empty():
		var text: String = store.saved_text()
		var file := FileAccess.open(finished, FileAccess.WRITE)
		if file != null:
			file.store_string(text)
			file.close()
		out["written"] = file != null
	_free([assistant, builder, world])
	return out


## What shows and what holds of [param model]: parts, seen plain, and the
## exact check weighed.
func _measures(assistant: Assistant, model: Assistant.Model) -> Dictionary:
	var faces: Dictionary = Style.faces(assistant._faces_parts(model))
	var report: Dictionary = await assistant._checked(model, true, true)
	var over: int = 0
	var worst: float = 0.0
	var tips: bool = false
	var balance: Variant = report.get("balance")
	if balance is Balance.Report and not (balance as Balance.Report).empty:
		tips = (balance as Balance.Report).margin < 0.0
		for one: Balance.JointLoad in (balance as Balance.Report).joints:
			if one.ratio > 1.0 or one.holds_nothing():
				over += 1
			if not one.holds_nothing():
				worst = maxf(worst, one.ratio)
	return {"parts": model.placements.size(), "plain": float(faces.get("all", -1.0)),
		"views": faces.get("views", {}), "over_load": over, "worst_ratio": worst,
		"tips": tips, "pieces": int(report.get("pieces", 0)),
		"unheld": (report.get("unheld", []) as Array).size(),
		"colliding": (report.get("colliding", []) as Array).size()}


## How far the outline moved between [param was] and [param now], each view:
## the farthest cell filled or emptied from the outline on the other side,
## in LDU, and how many moved past a plate (8 LDU, so two cells up or one
## across).
func _moved(was: FacesFinish.Outline, now: FacesFinish.Outline) -> Dictionary:
	var out: Dictionary = {}
	var names: Array[String] = ["front", "side", "above"]
	for v: int in FacesFinish.VIEWS.size():
		var side: bool = bool((FacesFinish.VIEWS[v] as Array)[2])
		var a: Dictionary = was.views[v]
		var b: Dictionary = now.views[v]
		var farthest: float = 0.0
		var past: int = 0
		var changed: int = 0
		for pair: Array in [[b, a], [a, b]]:
			var these: Dictionary = pair[0]
			var other: Dictionary = pair[1]
			for raw: Variant in these:
				var cell: Vector2i = raw
				if other.has(cell):
					continue
				changed += 1
				var near: Vector2i = _nearest(cell, other, side)
				var up: float = FacesFinish.UP if side else FacesFinish.ACROSS
				farthest = maxf(farthest, maxf(absi(near.x) * FacesFinish.ACROSS,
					absi(near.y) * up))
				# A plate is a cell across (10 LDU, the nearest to 8) and two up.
				if absi(near.x) > FacesFinish.NEAR_ACROSS \
						or absi(near.y) > (FacesFinish.NEAR_UP if side else FacesFinish.NEAR_ACROSS):
					past += 1
		out[names[v]] = {"changed": changed, "farthest": farthest, "past_a_plate": past}
	return out


## The offset in cells from [param cell] to the nearest cell of [param cells]
## by LDU, searched to 12 cells out; (99, 99) past that.
func _nearest(cell: Vector2i, cells: Dictionary, side: bool) -> Vector2i:
	var up: float = FacesFinish.UP if side else FacesFinish.ACROSS
	var best: float = 1.0e9
	var at := Vector2i(99, 99)
	for r: int in range(1, 13):
		if float(r - 1) * minf(FacesFinish.ACROSS, up) > best:
			break
		for du: int in range(-r, r + 1):
			for dw: int in range(-r, r + 1):
				if maxi(absi(du), absi(dw)) != r or not cells.has(cell + Vector2i(du, dw)):
					continue
				var away: float = maxf(absi(du) * FacesFinish.ACROSS, absi(dw) * up)
				if away < best:
					best = away
					at = Vector2i(du, dw)
	return at


func _free(nodes: Array) -> void:
	for node: Node in nodes:
		node.queue_free()
