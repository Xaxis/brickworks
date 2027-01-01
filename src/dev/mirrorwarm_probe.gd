extends SceneTree
## The first lift after a paint never stalls the studio (mirrorwarm). On
## Orthanc with copies, a paint that left a copy in another colour made the
## next lift's ask of the copies (Assemblies.locked_in_copies) take 190-271 ms
## (reds376 5b): best_match laid the copy as it is, every part on its twin's
## place turned as it is but one in another colour, and then tried it
## mirrored, and Mirror weighed each of its 19 shapes for the first time,
## about 10 ms a shape. A mirror moves and turns parts and never recolours
## one, so where the colours differ it cannot lay the copy exactly, and it
## cannot lay more than every part turned as it is: that pass cannot change
## the answer.
##
## On Orthanc opened with copies (liftsame's: tower_guard placed twice at the
## top with horn_tip_front_left placed twice inside it), each case cold
## (Mirror's weighings let go, the index made again by the edit) then again:
## - a paint on a part of the nested copy, then that copy lifted whole and
##   but one part, a part locked in its twin in the other copy round it: the
##   ask under 50 ms cold of its own (ProbeTime), no shape weighed for it,
##   the words the same as asked of pre261's (src/dev/lift_same_old.gd, its
##   best_match verbatim);
## - the same after a paint on a part of the copy round it, not in the
##   nested one;
## - the same after a move, printed: a moved copy may lie on its twin
##   mirrored, so the mirror is still tried and weighs its shapes;
## - the paint and the lift as a person makes them, a frame at a time, the
##   builder's lift asking the copies: no frame over 33 ms of its own;
## - best_match and exact_match of every pair of copies, painted and not,
##   and of parts laid by hand (handed parts whose colours a mirror swaps,
##   parts the same either way whose colours trade places, a copy one part
##   short, a mirrored copy in its colours and in others): each answer the
##   same as pre261's (src/dev/lift_same_old.gd) to the field (exact_match's
##   where pre261's is exact; its one caller reads no other), and the copies
##   only a mirror lays still laid mirrored.
## Then each shape of the copy weighed by Mirror for the first time, ms, a
## measure: what any mirror's first look at it costs.
##
##   godot --headless --path . --script src/dev/mirrorwarm_probe.gd

const Old := preload("res://src/dev/lift_same_old.gd")
const ORTHANC := "res://models/orthanc.ldr"
## Each bar is the app's own time, as ProbeTime judges it (the clock less the
## main thread's wait for a CPU, the bar 3x past the box's cores). On the
## clock alone, nightly-20261231 and -20270101 failed at 61.6 ms and 34.7 ms
## (load 17-104), and a tree of 12-20 run at the same moments failed 2 runs
## of 3 as the new one did (nightreds): the box's, not the app's. The stall
## this guards was 190-271 ms calm, and a shape weighed fails at any load.
const ASK_BAR_MS := 50.0
const FRAME_BAR_MS := 33.0

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _assemblies: Assemblies
var _old: Assemblies


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(1500.0).timeout.connect(func() -> void:
		print("mirrorwarm probe: not finished in time")
		quit(1))
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	(_main.get("_store") as ModelStore).keeps = false
	_assemblies = (_main.get("_shell") as Shell).assemblies
	var placed: int = await _open_text(_orthanc_copied())
	await _settle()
	var guard: String = _biggest_copied_top()
	var copies: PackedStringArray = _assemblies.copies_of(guard) if not guard.is_empty() \
		else PackedStringArray()
	var nested: String = _copied_inside(guard)
	if not _check("Orthanc copied opened (%d parts): %s (%d parts) has a copy (%s), %s inside it has one"
			% [placed, guard, _assemblies.ids_under(guard).size(), ", ".join(copies), nested],
			placed > 8000 and not copies.is_empty() and not nested.is_empty()):
		await _end()
		return
	print("\n== the ask after a paint, cold then again")
	await _edit_then_ask("paint", "a part of the nested copy", nested, "", nested, copies[0], true)
	await _edit_then_ask("paint", "a part of the copy round it", guard, nested, nested, copies[0],
		true)
	print("\n== the ask after a move, cold then again (a measure: a mirror may lay a moved copy)")
	await _edit_then_ask("move", "a part of the nested copy", nested, "", nested, copies[0], false)
	print("\n== the paint and the lift as a person makes them, a frame at a time")
	await _walk(nested, guard, copies[0])
	print("\n== best_match and exact_match as pre261 answered them")
	_same_fits()
	print("\n== each shape of the copy weighed by Mirror for the first time (a measure)")
	_first_looks(guard)
	await _end()


func _end() -> void:
	_builder.unlock_all()
	print("\nmirrorwarm probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- the ask ----------------------------------------------------------------------


## [param edit] ("paint" or "move") made on a part of [param edited] not
## under [param keep_out], a part locked in [param twin]'s copy of
## [param lifted_path] (or in [param twin]), then [param lifted_path] lifted
## whole and but one part, each asked cold and again. With [param bar], each
## cold ask under ASK_BAR_MS of its own and weighing no shape; else its
## times printed.
func _edit_then_ask(edit: String, what: String, edited: String, keep_out: String,
		lifted_path: String, twin: String, bar: bool) -> void:
	_builder.unlock_all()
	var own: Array = []
	for brick_id: int in _assemblies.ids_under(edited):
		var part: BrickWorld.Brick = _world.get_brick(brick_id)
		if keep_out.is_empty() or not Assemblies.path_of(part).begins_with(keep_out):
			own.append(brick_id)
	var brick: BrickWorld.Brick = _world.get_brick(int(own[own.size() / 2]))
	if edit == "paint":
		_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
	else:
		var to: Transform3D = brick.transform
		to.origin += Vector3(0.0, 6.0 * BrickLattice.STUD, 0.0)
		_builder.move_bricks({brick.id: to})
	var twin_inside: String = Assemblies.join(twin, Assemblies.leaf(lifted_path))
	var held: int = int(_assemblies.ids_under(twin_inside)[0]) \
		if not _assemblies.ids_under(twin_inside).is_empty() else _a_part_not_in(twin, lifted_path)
	_builder.locked[held] = true
	var lifted: Array = Array(_assemblies.ids_under(lifted_path))
	var but_one: Array = lifted.duplicate()
	but_one.remove_at(0 if not but_one.has(brick.id) else but_one.find(brick.id))
	for asked: Array in [["whole", lifted], ["but one part", but_one]]:
		var said: String = ""
		var took: Array = []
		var weighed: Array = []
		for cold: bool in [true, false]:
			if cold:
				Mirror.forget()
				_assemblies.set("_indexed", false)
				_assemblies.set("_copies_key", [])
			var shapes: int = Mirror._found.size()
			var span := ProbeTime.Span.new()
			said = _assemblies.locked_in_copies(asked[1])
			took.append(span.end())
			weighed.append(Mirror._found.size() - shapes)
		var read: Dictionary = _assemblies.ask_read.duplicate()
		var was: String = _old_ask(asked[1])
		var cold: ProbeTime.Span = took[0]
		var words: String = "after a %s on %s (%s), %s lifted %s (%d parts), a lock in %s: cold %s, %d shapes weighed%s; again %.1f ms; copies laid %.1f ms of it" \
			% [edit, what, brick.part_id, lifted_path, asked[0], (asked[1] as Array).size(),
			Assemblies.path_of(_world.get_brick(held)),
			cold.said(), int(weighed[0]),
			" (bar %.0f ms, none)" % (ASK_BAR_MS * cold.slack()) if bar else "",
			(took[1] as ProbeTime.Span).ms, int(read["copies_us"]) / 1000.0]
		if bar:
			_check(words, cold.own < ASK_BAR_MS * cold.slack() and int(weighed[0]) == 0)
		else:
			print("  MIRRORWARM measure: " + words)
		_check("  the words as pre261's: \"%s\"%s" % [said, "" if said == was
				else " (pre261: \"%s\")" % was], said == was)
	_builder.unlock_all()
	_builder.undo()
	await _frames(4)


## The answer pre261's ask gives to [param ids] on the model as it is, asked
## afresh (its best_match and exact_match verbatim).
func _old_ask(ids: Array) -> String:
	_old = Old.new()
	_old.world = _world
	_old.builder = _builder
	_old.library = _assemblies.library
	_old.scenery = _assemblies.scenery
	_old.lift = _assemblies.lift
	_old.entered = _assemblies.entered
	return _old.locked_in_copies(ids)


func _a_part_not_in(path: String, other: String) -> int:
	for brick_id: int in _assemblies.ids_under(path):
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick != null and not Assemblies.path_of(brick).begins_with(other):
			return brick_id
	return int(_assemblies.ids_under(path)[0])


# -- the walk ---------------------------------------------------------------------


## A part of [param nested] painted, frames drawn, a part of [param twin]
## locked, then [param nested]'s parts picked and lifted by the builder
## (lift_selection, which asks the copies through copies_lock) and put back:
## each frame's time from the paint to after the lift.
func _walk(nested: String, guard: String, twin: String) -> void:
	_builder.unlock_all()
	Mirror.forget()
	var ids: Array = Array(_assemblies.ids_under(nested))
	var brick: BrickWorld.Brick = _world.get_brick(int(ids[0]))
	var held: int = _a_part_not_in(twin, nested)
	var frames: Array = []
	var waits: Array = []
	var busy: float = ProbeTime.box_load()
	var last: int = Time.get_ticks_usec()
	var last_waited: float = ProbeTime.waited_ms()
	var asks: Array = []
	var lifted: int = 0
	for step: int in 24:
		if step == 2:
			_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
		if step == 8:
			_builder.locked[held] = true
		if step == 12:
			_builder.clear_selection()
			for brick_id: Variant in ids:
				_builder.selection[int(brick_id)] = true
			_builder.selection_changed.emit(_builder.selection.size())
		if step == 14:
			var shapes: int = Mirror._found.size()
			lifted = _builder.lift_selection()
			asks.append(_assemblies.ask_read.duplicate())
			asks.append(Mirror._found.size() - shapes)
		if step == 18:
			_builder.cancel_carry()
			_builder.clear_selection()
		await process_frame
		var now: int = Time.get_ticks_usec()
		var waited: float = ProbeTime.waited_ms()
		frames.append((now - last) / 1000.0)
		waits.append(waited - last_waited)
		last = now
		last_waited = waited
	# Each frame's own time: the clock's less the main thread's wait for a
	# CPU in it (ProbeTime).
	var most: float = 0.0
	var at: int = 0
	for n: int in range(2, frames.size()):
		var own: float = maxf(float(frames[n]) - float(waits[n]), 0.0)
		if own > most:
			most = own
			at = n
	var said := PackedStringArray()
	for ms: float in frames:
		said.append("%.1f" % ms)
	print("  frames ms (paint at 2, lock at 8, pick at 12, lift at 14, put back at 18): %s"
		% " ".join(said))
	busy = maxf(busy, ProbeTime.box_load())
	var slack: float = ProbeTime.slack(busy)
	_check("paint then lift of %s (%d parts, %d lifted, a lock in %s): longest frame %.1f ms of its own (frame %d: %.1f on the clock, %.1f waiting for a CPU; %s), bar %.0f; the lift's ask %.1f ms, %d shapes weighed"
		% [nested, ids.size(), lifted, twin, most, at, float(frames[at]), float(waits[at]),
		ProbeTime.load_said(busy), FRAME_BAR_MS * slack,
		int((asks[0] as Dictionary).get("us", 0)) / 1000.0 if not asks.is_empty() else -1.0,
		int(asks[1]) if asks.size() > 1 else -1],
		most < FRAME_BAR_MS * slack and lifted > 0)
	_builder.unlock_all()
	_builder.undo()
	await _frames(4)


# -- the fits ---------------------------------------------------------------------


## best_match and exact_match of every pair of copies of the model, then
## after a paint on each, then of parts laid by hand, as pre261's answer.
func _same_fits() -> void:
	_old_ask([])
	var pairs: Array = []
	var seen: Dictionary = {}
	for path: String in _assemblies.paths():
		for other: String in _assemblies.copies_of(path):
			var key: String = path + "|" + other
			if not seen.has(key):
				seen[key] = true
				pairs.append([_assemblies.content(path), _assemblies.content(other),
					"%s on %s" % [path, other]])
	var count: int = pairs.size()
	for n: int in count:
		var a: Array = (pairs[n][0] as Array).duplicate(true)
		if a.is_empty():
			continue
		var item: Dictionary = a[n % a.size()]
		item["color"] = 4 if int(item["color"]) != 4 else 1
		pairs.append([a, pairs[n][1], "%s, a part painted" % pairs[n][2]])
		var short: Array = (pairs[n][0] as Array).slice(1)
		if not short.is_empty():
			pairs.append([short, pairs[n][1], "%s, one part short" % pairs[n][2]])
	pairs.append_array(_laid_by_hand())
	var differ := PackedStringArray()
	var mirrored: int = 0
	for pair: Array in pairs:
		for kind: String in ["best_match", "exact_match"]:
			var mine: Dictionary = _assemblies.call(kind, pair[0], pair[1])
			var was: Dictionary = _old.call(kind, pair[0], pair[1])
			if bool(was.get("mirrored", false)) and bool(was.get("exact", false)):
				mirrored += 1
			# exact_match's one caller (_copy_fit) reads a fit only when exact.
			var why: String = _differs(mine, was) if kind == "best_match" or bool(was["exact"]) \
				else ("exact, pre261 not" if bool(mine["exact"]) else "")
			if not why.is_empty() and differ.size() < 10:
				differ.append("%s %s: %s" % [kind, pair[2], why])
	_check("%d pairs (%d of copies in the model, painted, one short and laid by hand), best_match and exact_match each: %d answers unlike pre261's%s; %d laid exactly only mirrored"
		% [pairs.size(), count, differ.size(), "" if differ.is_empty() else " (%s)" % "; ".join(differ),
		mirrored], differ.is_empty() and mirrored >= 3)


## Where two fits differ, in words; "" where every field is the same.
static func _differs(mine: Dictionary, was: Dictionary) -> String:
	for key: String in was:
		if not mine.has(key):
			return "no %s" % key
		var a: Variant = mine[key]
		var b: Variant = was[key]
		if a is Transform3D and b is Transform3D:
			if not (a as Transform3D).is_equal_approx(b):
				return "%s %s, pre261 %s" % [key, a, b]
		elif str(a) != str(b):
			return "%s %s, pre261 %s" % [key, str(a).left(80), str(b).left(80)]
	for key: String in mine:
		if not was.has(key):
			return "%s, which pre261 has not" % key
	return ""


## Parts laid by hand: [a, b, words]. A right and a left wing, each where the
## other's reflection is, in red and blue, with a brick between: laid on its
## mirror image (the same places, the wings' colours traded), only the mirror
## lays it in colour, and the colours alone say nothing against it. Then the
## same in other colours (neither lays it), wings not each other's
## reflection with their colours traded (neither), two bricks whose colours
## trade places, and a pair one part short.
func _laid_by_hand() -> Array:
	var out: Array = []
	var library: PartLibrary = _assemblies.library
	var right: String = "41769" if library.parts.has("41769") else "41769a"
	var at_r := Transform3D(Basis.IDENTITY, Vector3(40, -8, 0))
	var reflected: Dictionary = Mirror.image(library, right, at_r, 0, 0.0)
	var left: String = reflected["part"]
	var brick_at := Transform3D(Basis.IDENTITY, Vector3(0, -24, 0))
	var a: Array = [{"part": right, "color": 4, "at": at_r, "id": 1},
		{"part": left, "color": 1, "at": reflected["at"], "id": 2},
		{"part": "3001", "color": 14, "at": brick_at, "id": 3}]
	var image: Array = []
	var other_colours: Array = []
	var away := Transform3D(Basis.IDENTITY, Vector3(200, 0, 40))
	for item: Dictionary in a:
		var laid: Dictionary = Mirror.image(library, item["part"], item["at"], 0, 0.0)
		image.append({"part": laid["part"], "color": item["color"],
			"at": away * (laid["at"] as Transform3D), "id": 10 + int(item["id"])})
		other_colours.append({"part": laid["part"], "color": 2 if int(item["color"]) != 2 else 5,
			"at": away * (laid["at"] as Transform3D), "id": 20 + int(item["id"])})
	out.append([a, image, "a wing pair on its mirror image (%s, %s)" % [right, left]])
	out.append([image, a, "a wing pair's mirror image on it"])
	out.append([a, other_colours, "a wing pair on its mirror image in other colours"])
	# Wings not each other's reflection, their colours traded where they are:
	# laid as it is, each in the other's colour, and no mirror lays it.
	var apart: Array = a.duplicate(true)
	apart[1]["at"] = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-60, -8, 20))
	var traded: Array = apart.duplicate(true)
	traded[0]["color"] = 1
	traded[1]["color"] = 4
	out.append([apart, traded, "wings not each other's reflection, their colours traded"])
	var bricks: Array = [{"part": "3001", "color": 4, "at": Transform3D(Basis.IDENTITY,
			Vector3(40, 0, 0)), "id": 31},
		{"part": "3001", "color": 1, "at": Transform3D(Basis.IDENTITY, Vector3(-40, 0, 0)), "id": 32}]
	var bricks_traded: Array = bricks.duplicate(true)
	bricks_traded[0]["color"] = 1
	bricks_traded[1]["color"] = 4
	out.append([bricks, bricks_traded, "two bricks whose colours trade places"])
	out.append([a.slice(0, 2), image, "a wing pair one part short of its mirror image"])
	return out


# -- the first looks --------------------------------------------------------------


## Each shape of [param path] weighed by Mirror for the first time and again,
## ms: a measure, printed.
func _first_looks(path: String) -> void:
	var library: PartLibrary = _assemblies.library
	var parts: Dictionary = {}
	for item: Dictionary in _assemblies.content(path):
		parts[item["part"]] = true
	Mirror.forget()
	var total: int = 0
	var rows := PackedStringArray()
	for part: String in parts:
		var began: int = Time.get_ticks_usec()
		Mirror.image(library, part, Transform3D.IDENTITY, 0, 0.0)
		var cold: int = Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		Mirror.image(library, part, Transform3D.IDENTITY, 0, 0.0)
		var again: int = Time.get_ticks_usec() - began
		total += cold
		var mesh: Lbm.PartMesh = library.mesh_for(part)
		rows.append("%s %.1f/%.2f (%d tris)" % [part, cold / 1000.0, again / 1000.0,
			mesh.triangle_count if mesh != null else 0])
	print("  MIRRORWARM first looks: %d shapes, %.1f ms in all, %.1f a shape" % [parts.size(),
		total / 1000.0, total / 1000.0 / maxf(parts.size(), 1.0)])
	print("  MIRRORWARM first looks, ms cold/again: %s" % ", ".join(rows))
	Mirror.forget()


# -- the model --------------------------------------------------------------------


## The model's copied paths at the top with the most parts.
func _biggest_copied_top() -> String:
	var best: String = ""
	var size: int = 0
	for path: String in _assemblies.paths():
		if path.contains("/") or _assemblies.copies_of(path).is_empty():
			continue
		var here: int = _assemblies.ids_under(path).size()
		if here > size:
			best = path
			size = here
	return best


## A copied path inside [param path].
func _copied_inside(path: String) -> String:
	if path.is_empty():
		return ""
	for other: String in _assemblies.paths():
		if Assemblies.parent_of(other) == path and not _assemblies.copies_of(other).is_empty():
			return other
	return ""


func _settle() -> void:
	for _n: int in 600:
		await process_frame
		if _assemblies.frames_current():
			break
	await _frames(10)


## [param text] opened as the bar opens a file; the parts placed.
func _open_text(text: String) -> int:
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(text, "model")
	bar.opened.emit(int(opened.get("placed", 0)))
	return int(opened.get("placed", 0))


## Orthanc with copies made in its file, as liftsame_probe makes it:
## horn_tip_back_left and grey_wizard placed twice at the top, tower_guard
## twice with horn_tip_front_left placed twice inside it.
func _orthanc_copied() -> String:
	var lines: PackedStringArray = FileAccess.get_file_as_string(ORTHANC).split("\n")
	var out := PackedStringArray()
	var file: String = ""
	for line: String in lines:
		var bare: String = line.strip_edges()
		if bare.to_lower().begins_with("0 file "):
			file = bare.substr(7).strip_edges().to_lower()
		out.append(line.trim_suffix("\r"))
		if not bare.begins_with("1 "):
			continue
		var name: String = bare.get_slice(" ", bare.get_slice_count(" ") - 1).to_lower()
		if file == "orthanc.ldr" and name in ["horn_tip_back_left.ldr", "grey_wizard.ldr",
				"tower_guard.ldr"]:
			var words: PackedStringArray = bare.split(" ", false)
			words[2] = str(float(words[2]) + 640.0)
			out.append(" ".join(words))
		elif file == "tower_guard.ldr" and out.size() > 0 and not out.has("0 liftsame"):
			out.append("0 liftsame")
			out.append("1 16 0 -400 0 1 0 0 0 1 0 0 0 1 horn_tip_front_left.ldr")
			out.append("1 16 200 -400 0 1 0 0 0 1 0 0 0 1 horn_tip_front_left.ldr")
	return "\n".join(out)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
