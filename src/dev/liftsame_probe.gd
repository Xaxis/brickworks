extends SceneTree
## Every lift's ask of the copies answered as pre261 answered it (liftsame,
## reds376). 04bac5909 made that ask (Assemblies.locked_in_copies) read only
## the parts that share a sub-model with a lock, and made its index keep the
## model's order in one pass; it is merged only if it answers every lift as
## pre261's did. pre261's ask is kept beside the app's (src/dev/
## lift_same_old.gd) and asked afresh of the model as it is at each lift
## (src/dev/lift_same.gd), so an index of the app's left stale by an edit
## shows as an answer unlike pre261's.
##
## On the Titanic (10294-1: 9,720 parts, 91 sub-models placed more than once,
## nested up to four deep), on Orthanc as it ships (each of its 18 sub-models
## placed once) and on Orthanc opened with copies made in its file (two of
## its sub-models placed twice at the top, a third placed twice there with a
## fourth placed twice inside it, so nested, and that fourth at the top too):
## rounds of locks, one to three a round, in a copy at the top, in a nested
## copy, in a sub-model placed once or on a loose part (none, one round in
## five), each with random lifts: one part, a copy whole, a copy but one part,
## a lock's twin copy whole, but one, or one part of it, the lock's own copy,
## a parent of copies, a random handful, a handful from copies, the whole
## model, a loose part, and lifts the builder makes of a selection
## (lift_selection, put back). And lifts asked right after an open, an edit
## (paint, move, delete, a part put in a copy, Make this copy unique,
## ungroup), its undo, its redo, a paste put down and a duplicate put down,
## with no frame between, so an index left as it was before the change shows.
## Then the Titanic opened again over the edited Orthanc. The count of
## answers unlike pre261's must be 0. Times: the app's ask, and pre261's
## asked cold and again (warm), mean and most ms per kind.
##
##   godot --headless --path . --script src/dev/liftsame_probe.gd
##
##   LIFTSAME_SEED=n    another draw (376 by default; the seed is printed)
##   LIFTSAME_ROUNDS=n  lock rounds a model (10 by default, 24 lifts a round)

const Same := preload("res://src/dev/lift_same.gd")
const TITANIC := "res://vendor/omr/files/10294-1.mpd"
const ORTHANC := "res://models/orthanc.ldr"
const KINDS: Array = ["one part", "copy whole", "copy but one", "twin of a lock whole",
	"twin of a lock but one", "a part in a twin of a lock", "a lock's own copy",
	"parent of copies", "a handful", "a handful in copies", "the whole model", "a loose part"]
## Lifts round an edited copy: these, then as many of KINDS.
const NEAR: Array = ["the copy whole", "the copy but one", "its twin whole", "its twin but one",
	"a part of its twin", "its parent"]
const EDITS: Array = ["paint", "move", "delete", "put in a copy", "make unique", "ungroup"]
const LIFTS_A_ROUND := 24

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _assemblies: Assemblies
var _verbs: EditVerbs
var _same: RefCounted
var _rng := RandomNumberGenerator.new()
## What is being asked, put before each case's words.
var _set: String = ""
## The locks of the round in words, put after each case's words.
var _locks_said: String = "none"
## Read afresh at each change, by an Assemblies of the probe's own, so
## picking a lift leaves the app's index as the change left it.
var _pick: Assemblies
var _top: Array = []
var _nested: Array = []
var _once: Array = []
var _loose: Array = []
var _all: Array = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(2400.0).timeout.connect(func() -> void:
		print("liftsame probe: not finished in time")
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
	_verbs = _main.get("_verbs")
	_same = Same.over(_main, "liftsame")
	var seed_said: String = OS.get_environment("LIFTSAME_SEED")
	_rng.seed = int(seed_said) if seed_said.is_valid_int() else 376
	var rounds_said: String = OS.get_environment("LIFTSAME_ROUNDS")
	var rounds: int = int(rounds_said) if rounds_said.is_valid_int() else 10
	print("liftsame: seed %d, %d rounds of %d lifts a model" % [_rng.seed, rounds, LIFTS_A_ROUND])
	await _model("Titanic", TITANIC, "", rounds, true)
	await _model("Orthanc", ORTHANC, "", rounds, false)
	await _model("Orthanc copied", "", _orthanc_copied(), rounds, true)
	await _model("Titanic again", TITANIC, "", 2, true)
	_builder.unlock_all()
	_failures += int(_same.call("report"))
	print("\nliftsame probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## [param name] opened (from [param path], or [param text] through the bar),
## asked at once, then [param rounds] rounds of locks and lifts, the edits
## and the pastes. [param copied]: whether it has copies to lock.
func _model(name: String, path: String, text: String, rounds: int, copied: bool) -> void:
	print("\n== %s" % name)
	_set = name
	_same.set("at", name + " ")
	var asked: int = int(_same.get("asked"))
	var refused: int = int(_same.get("refused"))
	_builder.unlock_all()
	var placed: int = 0
	if text.is_empty():
		placed = int(_main.call("_open", path))
	else:
		placed = await _open_text(text)
	# Right after the open, no frame between, a lock in a copy's twin among
	# the round's, and lifts round that copy first.
	_read_paths()
	_lock_round()
	var first: String = _copied()
	if not first.is_empty():
		_lock_near(first)
	_lifts("after an open", LIFTS_A_ROUND, first)
	await _frames(10)
	_read_paths()
	_check("%s opened (%d parts): %d copied paths at the top, %d nested, %d placed once, %d loose"
		% [name, placed, _top.size(), _nested.size(), _once.size(), _loose.size()],
		placed > 8000 and (not copied or (not _top.is_empty() and not _nested.is_empty())))
	for _round: int in rounds:
		_lock_round()
		_lifts("random", LIFTS_A_ROUND)
		_builder_lifts(2)
		await process_frame
	await _edits()
	await _pastes()
	_builder.unlock_all()
	var here: int = int(_same.get("asked")) - asked
	var no: int = int(_same.get("refused")) - refused
	_check("%s: %d lifts asked of both, %d of them refused for a lock in a copy"
		% [name, here, no], here >= 200 and (no > 0 or not copied))


# -- the model's paths ------------------------------------------------------------


## Every path of the model as it is now, read by a new Assemblies of the
## probe's: the copied ones at the top and nested, those placed once, and the
## loose parts.
func _read_paths() -> void:
	_pick = Assemblies.new()
	_pick.world = _world
	_pick.builder = _builder
	_pick.library = _assemblies.library
	_pick.scenery = _assemblies.scenery
	_pick.lift = _assemblies.lift
	_pick.entered = _assemblies.entered
	_top.clear()
	_nested.clear()
	_once.clear()
	_loose.clear()
	_all.clear()
	var paths: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		_all.append(brick.id)
		var path: String = Assemblies.path_of(brick)
		if path.is_empty():
			_loose.append(brick.id)
		while not path.is_empty() and not paths.has(path):
			paths[path] = true
			path = Assemblies.parent_of(path)
	for path: String in paths:
		if _pick.copies_of(path).is_empty():
			_once.append(path)
		elif path.contains("/"):
			_nested.append(path)
		else:
			_top.append(path)


func _any(from: Array) -> Variant:
	return null if from.is_empty() else from[_rng.randi() % from.size()]


## A copied path, at the top or nested.
func _copied() -> String:
	var from: Array = _nested if _rng.randi_range(0, 1) == 0 and not _nested.is_empty() else _top
	return str(_any(from)) if not from.is_empty() else ""


func _under(path: String) -> Array:
	return Array(_pick.ids_under(path)) if not path.is_empty() else []


func _but_one(ids: Array) -> Array:
	if ids.size() < 2:
		return ids
	var left: Array = ids.duplicate()
	left.remove_at(_rng.randi() % left.size())
	return left


## A copy of [param path] or of one round it.
func _twin_of(path: String) -> String:
	var levels: Array = []
	while not path.is_empty():
		if not _pick.copies_of(path).is_empty():
			levels.append(path)
		path = Assemblies.parent_of(path)
	var level: Variant = _any(levels)
	return "" if level == null else str(_any(Array(_pick.copies_of(str(level)))))


## The lowest path round [param path] that has copies, or "".
func _copied_round(path: String) -> String:
	while not path.is_empty():
		if not _pick.copies_of(path).is_empty():
			return path
		path = Assemblies.parent_of(path)
	return ""


# -- locks ------------------------------------------------------------------------


## A round's locks: none one round in five, else one to three, each in a copy
## at the top, a nested copy, a sub-model placed once or on a loose part.
func _lock_round() -> void:
	_builder.unlock_all()
	var said := PackedStringArray()
	if _rng.randi_range(0, 4) != 0:
		for _n: int in _rng.randi_range(1, 3):
			var where: String = str(_any(["top", "top", "nested", "nested", "once", "loose"]))
			var from: Array = _loose
			match where:
				"top": from = _under(str(_any(_top))) if not _top.is_empty() else []
				"nested": from = _under(str(_any(_nested))) if not _nested.is_empty() else []
				"once": from = _under(str(_any(_once))) if not _once.is_empty() else []
			var locked: Variant = _any(from)
			if locked != null:
				_builder.locked[int(locked)] = true
				said.append("%s #%d" % [where, int(locked)])
	_locks_said = "none" if said.is_empty() else ", ".join(said)


## A lock in a copy of [param path] or of one round it, the round's others
## kept: what an edited copy's twin is most often asked with.
func _lock_near(path: String) -> void:
	var twin: String = _twin_of(path)
	var locked: Variant = _any(_under(twin))
	if locked != null:
		_builder.locked[int(locked)] = true
		_locks_said += ", twin %s #%d" % [twin, int(locked)]


# -- lifts ------------------------------------------------------------------------


## [param count] lifts, asked of both, the first of them round [param near]
## when given.
func _lifts(when: String, count: int, near: String = "") -> void:
	for n: int in count:
		var kind: String = str(NEAR[n]) if not near.is_empty() and n < NEAR.size() \
			else str(_any(KINDS))
		var ids: Array = _lift_of(kind, near)
		if ids.is_empty():
			ids = [_any(_all)] if not _all.is_empty() else []
			kind += " (none; one part)"
		if ids.is_empty():
			continue
		var began: int = Time.get_ticks_usec()
		var said: String = _assemblies.locked_in_copies(ids)
		_same.call("compare", ids, said, Time.get_ticks_usec() - began,
			"%s %s: %s%s; locks %s" % [_set, when, kind,
			"" if near.is_empty() else " (%s)" % near, _locks_said])


func _lift_of(kind: String, near: String) -> Array:
	var locks: Array = _builder.locked.keys()
	var lock_path: String = ""
	if not locks.is_empty():
		var held: BrickWorld.Brick = _world.get_brick(int(_any(locks)))
		if held != null:
			lock_path = Assemblies.path_of(held)
	match kind:
		"one part":
			return [_any(_all)] if not _all.is_empty() else []
		"copy whole":
			return _under(_copied())
		"copy but one":
			return _but_one(_under(_copied()))
		"twin of a lock whole":
			return _under(_twin_of(lock_path))
		"twin of a lock but one":
			return _but_one(_under(_twin_of(lock_path)))
		"a part in a twin of a lock":
			var twin: Array = _under(_twin_of(lock_path))
			return [_any(twin)] if not twin.is_empty() else []
		"a lock's own copy":
			return _under(_copied_round(lock_path))
		"parent of copies":
			return _under(Assemblies.parent_of(str(_any(_nested)))) if not _nested.is_empty() else []
		"a handful":
			var some: Array = []
			for _n: int in _rng.randi_range(2, 60):
				some.append(_any(_all))
			return _unique(some)
		"a handful in copies":
			var from: Array = []
			for _n: int in _rng.randi_range(1, 3):
				from.append_array(_under(_copied()))
			var some: Array = []
			if not from.is_empty():
				for _n: int in _rng.randi_range(2, 40):
					some.append(_any(from))
			return _unique(some)
		"the whole model":
			return _all.duplicate()
		"a loose part":
			return [_any(_loose)] if not _loose.is_empty() else []
		"the copy whole":
			return _under(near)
		"the copy but one":
			return _but_one(_under(near))
		"its twin whole":
			return _under(_twin_of(near))
		"its twin but one":
			return _but_one(_under(_twin_of(near)))
		"a part of its twin":
			var twin: Array = _under(_twin_of(near))
			return [_any(twin)] if not twin.is_empty() else []
		"its parent":
			return _under(Assemblies.parent_of(near))
	return []


func _unique(ids: Array) -> Array:
	var seen: Dictionary = {}
	for brick_id: Variant in ids:
		if brick_id != null:
			seen[int(brick_id)] = true
	return seen.keys()


## [param count] lifts the builder makes of a selection, as a drag begins
## (lift_selection asks the copies through copies_lock, which the comparer
## holds), each put back where it was.
func _builder_lifts(count: int) -> void:
	for _n: int in count:
		var ids: Array = _lift_of(str(_any(["copy but one", "twin of a lock but one",
			"a part in a twin of a lock", "a handful in copies", "copy whole"])), "")
		if ids.is_empty():
			continue
		_select(ids)
		if _builder.lift_selection() > 0:
			_builder.cancel_carry()
		_builder.clear_selection()


func _select(ids: Array) -> void:
	_builder.clear_selection()
	for brick_id: Variant in ids:
		_builder.selection[int(brick_id)] = true
	_builder.selection_changed.emit(_builder.selection.size())


# -- right after a change -----------------------------------------------------------


## Each edit on a copied sub-model, three times, then its undo, its redo and
## its undo again, every one asked straight after, no frame between.
func _edits() -> void:
	for edit: String in EDITS:
		for _n: int in 3:
			_builder.unlock_all()
			var copy: String = _copied()
			if copy.is_empty():
				break
			var made: String = _edit(edit, copy)
			_after("after a %s" % edit, copy, made)
			if _builder.undo():
				_after("after a %s undone" % edit, copy, "")
				if _builder.redo():
					_after("after a %s redone" % edit, made if not made.is_empty() else copy, "")
					if _builder.undo():
						_after("after a %s undone again" % edit, copy, "")
			await _frames(2)


## The paths read again and a round's locks laid, one near [param copy], then
## lifts round [param copy] (or [param made], the path it became) and others.
func _after(when: String, copy: String, made: String) -> void:
	_builder.unlock_all()
	_read_paths()
	var near: String = made if not made.is_empty() and _pick.ids_under(made).size() > 0 else copy
	if _pick.ids_under(near).is_empty():
		near = _copied()
	_lock_round()
	if not near.is_empty():
		_lock_near(near)
	_lifts(when, 10, near)


## [param edit] made on a part of [param copy]: what the copy is now called
## when the edit renamed it, else "".
func _edit(edit: String, copy: String) -> String:
	var ids: Array = _under(copy)
	if ids.is_empty():
		return ""
	var brick: BrickWorld.Brick = _world.get_brick(int(_any(ids)))
	match edit:
		"paint":
			_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
		"move":
			var to: Transform3D = brick.transform
			to.origin += Vector3(0.0, 6.0 * BrickLattice.STUD, 0.0)
			_builder.move_bricks({brick.id: to})
		"delete":
			_select([brick.id])
			_builder.remove_selection()
		"put in a copy":
			var at: Transform3D = brick.transform
			at.origin += Vector3(0.0, 6.0 * BrickLattice.STUD, 0.0)
			_builder.put_part("3024", 4, at, Assemblies.path_of(brick))
		"make unique":
			return _assemblies.make_unique(copy)
		"ungroup":
			_assemblies.ungroup(copy)
			return Assemblies.parent_of(copy)
	return ""


## A copy's parts copied and pasted, then duplicated, each put down beside the
## model and asked at once; the duplicate's undo asked too.
func _pastes() -> void:
	for _n: int in 3:
		_builder.unlock_all()
		var copy: String = _copied()
		if copy.is_empty():
			return
		_select(_under(copy))
		_verbs.copy()
		_verbs.paste()
		var put: int = _put_down_now()
		_after("after a paste", copy, "")
		_builder.cancel_carry()
		await _frames(2)
		_builder.unlock_all()
		_read_paths()
		copy = _copied()
		_select(_under(copy))
		_verbs.duplicate_selection(false)
		var twin: int = _put_down_now()
		_after("after a duplicate", copy, "")
		_builder.cancel_carry()
		print("  pasted %s (#%d) and duplicated %s (#%d)" % [copy, put, copy, twin])
		if _builder.undo():
			_after("after a duplicate undone", copy, "")
		await _frames(2)


## What is in hand put down beside the model, no frame after: the id put, or 0.
func _put_down_now() -> int:
	var carry: Carry = _builder.carrying
	if carry == null:
		return 0
	var low := Vector3(INF, INF, INF)
	var high := -low
	for brick: BrickWorld.Brick in _world.bricks():
		low = low.min(brick.transform.origin)
		high = high.max(brick.transform.origin)
	var room: float = 4.0 * BrickLattice.STUD
	carry.stand_where_lifted(_builder.lattice, _builder)
	carry.pin()
	for k: int in 6:
		var by := Vector3(high.x - low.x + room * (k + 1), 0.0, 0.0)
		if carry.show_moved(Transform3D(Basis.IDENTITY, by), _builder.lattice, _builder):
			return _builder.place()
	return 0


# -- the files ----------------------------------------------------------------------


## [param text] opened as the bar opens a file; the parts placed.
func _open_text(text: String) -> int:
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(text, "model")
	bar.opened.emit(int(opened.get("placed", 0)))
	return int(opened.get("placed", 0))


## Orthanc with copies made in its file: horn_tip_back_left and grey_wizard
## placed twice at the top, tower_guard twice with horn_tip_front_left placed
## twice inside it (nested copies), horn_tip_front_left still at the top too.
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
			out.append(_moved(bare, 640.0))
		elif file == "tower_guard.ldr" and out.size() > 0 and not out.has("0 liftsame"):
			out.append("0 liftsame")
			out.append("1 16 0 -400 0 1 0 0 0 1 0 0 0 1 horn_tip_front_left.ldr")
			out.append("1 16 200 -400 0 1 0 0 0 1 0 0 0 1 horn_tip_front_left.ldr")
	return "\n".join(out)


## A type 1 line moved [param dx] LDU along x.
func _moved(line: String, dx: float) -> String:
	var words: PackedStringArray = line.split(" ", false)
	words[2] = str(float(words[2]) + dx)
	return " ".join(words)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
