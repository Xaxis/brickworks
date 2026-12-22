## Simple's Turn finds room as a person turning a brick between others does
## (padfix, 2026-12-22): devicewalk's iPad side by side put three 2 x 4s
## down end to end with the second a stud over the first's middle in front,
## and Turn said "No room to turn it there" every night since 12-17, though
## the row behind was free.
##
##   godot --headless --path . --script src/dev/simpleturn_probe.gd
##   tools/probe.sh simpleturn_probe
##
## Cases, each a model opened as a person's File, Open is, the middle 2 x 4
## chosen and turned by Builder.turn_selection_fitting (SimpleLayer's Turn):
## - walk: the walk's three (one end to end, one over its middle in front):
##   the plain turn refused; the fitting turn turns it a quarter, slid a stud
##   away from the one in front, still across the whole of where it stood,
##   in nothing; one Undo puts it back exactly.
## - boxed: a wall in front and behind as well: refused, nothing moved, the
##   history as it was, what is in the way lit (Builder.refused_by).
## - free: alone, it turns about its middle as the plain turn does, and four
##   turns bring it back exactly.
extends SceneTree

const ROW := "1 4 %d -24 %d 1 0 0 0 1 0 0 0 1 3001.dat\n"

var _failures: int = 0
var _main: Node
var _builder: Builder
var _world: BrickWorld


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(600.0).timeout.connect(func() -> void:
		print("simpleturn probe: not finished in time")
		quit(1))
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	var mid: String = ROW % [0, 0]
	var left: String = ROW % [-80, 0]
	var front: String = ROW % [40, 40]
	var back: String = ROW % [0, -40]

	print("\n== walk")
	await _open("0 walk\n" + mid + left + front)
	var middle: int = _middle()
	var was: Transform3D = _world.get_brick(middle).transform
	var box_was: AABB = _box(middle)
	var depth: int = _builder.history_depth()
	_builder.select_bricks([middle])
	_check("the plain turn about its middle is refused (%d)" % _builder.turn_selection(1),
		_world.get_brick(middle).transform.is_equal_approx(was))
	_builder.select_bricks([middle])
	var turned: int = _builder.turn_selection_fitting(1)
	var now: Transform3D = _world.get_brick(middle).transform
	var box_now: AABB = _box(middle)
	print("  was %s, now %s" % [_say(box_was), _say(box_now)])
	_check("the fitting turn turns it (%d)" % turned, turned == 1)
	_check("a quarter about up", is_equal_approx(absf((now.basis * Vector3.RIGHT).dot(was.basis * Vector3.RIGHT)), 0.0))
	_check("still across the whole of where it stood",
		box_now.position.x <= box_was.position.x + 0.5 and box_now.end.x >= box_was.end.x - 0.5
		or box_now.position.z <= box_was.position.z + 0.5 and box_now.end.z >= box_was.end.z - 0.5)
	_check("over its old place (%s)" % _say(box_now.intersection(box_was)),
		box_now.intersects(box_was))
	_check("in nothing: no other part's box crosses it", _crossed(middle).is_empty())
	_check("one step (%d to %d)" % [depth, _builder.history_depth()], _builder.history_depth() == depth + 1)
	_builder.undo()
	_check("one Undo puts it back exactly", _world.get_brick(middle).transform.is_equal_approx(was))

	print("\n== boxed")
	await _open("0 boxed\n" + mid + left + front + back)
	middle = _middle()
	was = _world.get_brick(middle).transform
	depth = _builder.history_depth()
	_builder.select_bricks([middle])
	turned = _builder.turn_selection_fitting(1)
	_check("refused (%d)" % turned, turned == 0)
	_check("nothing moved", _world.get_brick(middle).transform.is_equal_approx(was))
	_check("the history as it was", _builder.history_depth() == depth)
	_check("what is in the way lit (%s)" % str(_builder.refused_by), not _builder.refused_by.is_empty()
		and not _builder.refused_by.has(middle))

	print("\n== free")
	await _open("0 free\n" + mid)
	middle = _middle()
	was = _world.get_brick(middle).transform
	var centre: Vector3 = _box(middle).get_center()
	box_was = _box(middle)
	_builder.select_bricks([middle])
	turned = _builder.turn_selection_fitting(1)
	_check("turned in place, about its middle (%s to %s)" % [_say(box_was), _say(_box(middle))],
		turned == 1 and _box(middle).get_center().is_equal_approx(centre)
		and not _box(middle).is_equal_approx(box_was))
	for _n: int in 3:
		_builder.select_bricks([middle])
		_builder.turn_selection_fitting(1)
	_check("four turns bring it back exactly", _world.get_brick(middle).transform.is_equal_approx(was))

	print("\nsimpleturn probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _open(text: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(text, "model")
	bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(10)
	while BwDialog.newest() != null:
		BwDialog.newest().close(BwDialog.Result.DISMISSED)
		await _frames(2)


## The 2 x 4 whose box holds the model's first line's place: the middle one.
func _middle() -> int:
	var best: int = -1
	var least: float = INF
	for brick: BrickWorld.Brick in _world.bricks():
		var far: float = Vector2(brick.transform.origin.x, brick.transform.origin.z).length()
		if far < least:
			least = far
			best = brick.id
	return best


func _box(id: int) -> AABB:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	var library: PartLibrary = _main.get("_library")
	return (brick.transform * library.mesh_for(brick.part_id).bounds).abs()


## The other parts whose boxes cross [param id]'s by more than a touch.
func _crossed(id: int) -> Array:
	var mine: AABB = _box(id).grow(-0.5)
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.id != id and _box(brick.id).grow(-0.5).intersects(mine):
			out.append(brick.id)
	return out


func _say(box: AABB) -> String:
	return "x %d..%d z %d..%d" % [roundi(box.position.x), roundi(box.end.x), roundi(box.position.z),
		roundi(box.end.z)]
