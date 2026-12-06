## Dragging a part already on a big model: what a move costs, and where each
## drag puts it down (perfdrag).
##
##   godot --headless --path . --script src/dev/perfdrag_probe.gd
##   godot --headless --path . --script src/dev/perfdrag_probe.gd -- --cross --perfdrag-out=FILE
##
## A press on a part with the Select tool takes its whole sub-assembly
## (Builder.takes), 362 to 963 parts on 10218-1 and 10297-1, and up to
## perfdrag every move re-aimed all of it: 34 to 68 ms a move, and 0.3 to
## 3.2 s at worst (perfmap, 2026-12-06). Here, on four real sets, parts are
## pressed and dragged as a person drags them, through Main's own input
## handler, each move timed as the main thread's own time (its waits for a CPU
## left out, as bigmodel_probe's _clock). Each drag is let go where its ghost
## last stood clear, and the model's text hashed (sha256), then undone and
## hashed again. Each move's ghost (its frame and whether it may go down) is
## printed as one hash a drag, so two builds' runs compare drag by drag.
##
## --cross: each move's ghost is also worked out the way it was before
## perfdrag, with the functions the aim used then (BrickLattice.rise_onto
## over the footing, Builder.stud_feet_lift over every part the footing is
## of, a room test of every box moved), and the two must agree, frame and
## room, on every move. Both are timed, move by move, in the same process.
##
## Bars (the 2,000- and 3,000-part sets): a move under 8 ms at the 95th
## centile and never over 16 ms; every drag let go lands and undoes. Exits
## non-zero when one fails.
extends SceneTree

const SETS := ["res://vendor/omr/files/10218-1.mpd", "res://vendor/omr/files/10297-1.mpd",
	"res://vendor/omr/files/7641-1.mpd", "res://vendor/omr/files/75969-1.mpd"]
## Drags on each set, in the order of SETS: thirty in all.
const DRAGS := [8, 8, 7, 7]
## Which sets the time bars hold for (perfmap's 2,000 and 3,000 parts).
const TIMED := ["10218-1", "10297-1"]
const P95_BAR_MS := 8.0
const MOST_BAR_MS := 16.0

var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _verbs: EditVerbs
var _view: Rect2
var _own_clock: bool = false
var _cross: bool = false
var _moves: int = 60
var _failures: int = 0
var _mismatches: int = 0
## A slow move's pieces, timed as --cross asks them again ([method _aimed_before]).
var _pieces: Dictionary = {}
var _explain: bool = false


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	Engine.max_fps = 0
	_own_clock = FileAccess.file_exists("/proc/thread-self/schedstat")
	var out_path: String = ""
	var only: Array = []
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--cross":
			_cross = true
		elif argument.begins_with("--perfdrag-out="):
			out_path = argument.trim_prefix("--perfdrag-out=")
		elif argument.begins_with("--moves="):
			_moves = maxi(int(argument.trim_prefix("--moves=")), 4)
		elif argument.begins_with("--sets="):
			only = Array(argument.trim_prefix("--sets=").split(","))
	print("perfdrag: times are %s%s" % ["the main thread's own" if _own_clock else "the clock's",
		", each move checked against the aim before perfdrag" if _cross else ""])
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(150)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_verbs = _main.get("_verbs")
	var rows: Array = []
	for s: int in SETS.size():
		var path: String = SETS[s]
		var name: String = path.get_file().get_basename()
		if not only.is_empty() and not only.has(name):
			continue
		if not FileAccess.file_exists(path):
			print("perfdrag: %s is not in this checkout" % path)
			_failures += 1
			continue
		rows.append(await _one(path, DRAGS[s]))
	var drags: int = 0
	for row: Dictionary in rows:
		drags += (row["drags"] as Array).size()
		var name: String = row["set"]
		var moves: Array = row["move_ms"]
		var stats: Dictionary = _stats(moves)
		row["stats"] = stats
		print("perfdrag: %s, %d parts: %d drags, %d moves: median %.2f ms, p95 %.2f, most %.2f; "
			% [name, row["parts"], (row["drags"] as Array).size(), moves.size(), stats["p50"],
			stats["p95"], stats["most"]] + "pick-up most %.1f ms" % _stats(row["pickup_ms"])["most"])
		if _cross:
			var then: Dictionary = _stats(row["before_ms"])
			print("perfdrag: %s as aimed before perfdrag, the same moves: median %.2f ms, p95 %.2f, most %.2f"
				% [name, then["p50"], then["p95"], then["most"]])
		if TIMED.has(name):
			_check("%s: a move under %.0f ms at the 95th centile (%.2f)" % [name, P95_BAR_MS,
				stats["p95"]], stats["p95"] < P95_BAR_MS)
			_check("%s: no move over %.0f ms (%.2f)" % [name, MOST_BAR_MS, stats["most"]],
				stats["most"] <= MOST_BAR_MS)
	_check("thirty drags made (%d)" % drags, only.size() > 0 or drags == 30)
	if _cross:
		_check("every move aimed as before perfdrag (%d differ)" % _mismatches, _mismatches == 0)
	if not out_path.is_empty():
		var file: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"sets": rows, "failures": _failures}, " "))
		file.close()
		print("perfdrag: written to %s" % out_path)
	print("perfdrag: %s" % ("every drag follows the hand and lands as it did"
		if _failures == 0 else "%d checks failed" % _failures))
	quit(1 if _failures > 0 else 0)


## One set opened and dragged [param count] times.
func _one(path: String, count: int) -> Dictionary:
	_main.call("clear_model")
	await _frames(10)
	var name: String = path.get_file().get_basename()
	var result: Dictionary = _store.open_text(FileAccess.get_file_as_string(path), name)
	(_main.get("_bar") as ModelBar).opened.emit(int(result["placed"]))
	await _settled()
	_view = ((_main.call("model_cover") as Dictionary)["view"] as Rect2)
	var row: Dictionary = {"set": name, "parts": _world.brick_count() - _store.scenery.size(),
		"drags": [], "move_ms": [], "pickup_ms": [], "before_ms": []}
	# Parts under the pointer, by a grid over the model's view, the nearest
	# its middle first (perfmap's drag), then spread through the rest.
	var found: Array = []   ## [point, brick] each, each brick once
	var seen: Dictionary = {}
	for i: int in 24:
		for j: int in 16:
			var p: Vector2 = _view.position + Vector2((i + 0.5) / 24.0 * _view.size.x,
				(j + 0.5) / 16.0 * _view.size.y)
			var id: int = _verbs.brick_at(p)
			if id != 0 and not _store.scenery.has(id) and not seen.has(id):
				seen[id] = true
				found.append([p, id])
	var middle: Vector2 = _view.get_center()
	print("perfdrag: %s open, %d parts, the view %s, %d parts under the grid" % [name, row["parts"],
		_view, found.size()])
	found.sort_custom(func(a: Array, b: Array) -> bool:
		return (a[0] as Vector2).distance_to(middle) < (b[0] as Vector2).distance_to(middle))
	var tried: int = 0
	var next: int = 0
	var stride: int = maxi(1, found.size() / maxi(count * 2, 1))
	while (row["drags"] as Array).size() < count and next < found.size() and tried < count * 4:
		tried += 1
		var one: Dictionary = await _drag(found[next][0], (row["drags"] as Array).size())
		next += 1 if (row["drags"] as Array).is_empty() and one.is_empty() else stride
		if one.is_empty():
			continue
		one["set"] = name
		(row["drags"] as Array).append(one)
		(row["move_ms"] as Array).append_array(one["move_ms"])
		(row["pickup_ms"] as Array).append(one["pickup_ms"])
		(row["before_ms"] as Array).append_array(one.get("before_ms", []))
		print("PERFDRAG %s drag %d: part %s, %d carried, %d moves (%d clear): median %.2f ms, most %.2f, pick-up %.1f; trace %s; let go %s, model %s, undone %s"
			% [name, (row["drags"] as Array).size(), one["part"], one["carried"], one["moves"],
			one["clear"], _stats(one["move_ms"])["p50"], _stats(one["move_ms"])["most"],
			one["pickup_ms"], one["trace"], one["landed"], one["model"], one["undone"]])
	_check("%s: %d drags made" % [name, count], (row["drags"] as Array).size() == count)
	return row


## A press on the part at [param at], a drag through the model's view and a
## let go where the ghost last stood clear; {} where the press took no carry
## (a part on one joint is taken hold of on it, GrabDrag).
func _drag(at: Vector2, n: int) -> Dictionary:
	_verbs.set_mode("select")
	_builder.clear_selection()
	await _frames(2)
	var before: String = _model_hash()
	var depth: int = _builder.history_depth()
	# What Main's handler does as a press on a part moves past its slop
	# (Main._unhandled_input): the part, with the selection it is in and
	# what rests on it, taken up (EditVerbs.drag_start), and aimed.
	var camera: CadCamera = _main.get("_camera")
	var brick_id: int = _verbs.brick_at(at)
	var began: int = _clock()
	var dragging: bool = _verbs.drag_start(brick_id, false, false,
		[camera.ray_origin(at), camera.ray_normal(at)])
	_main.set("_dragging_part", dragging)
	if dragging:
		_main.call("_refresh_preview", at + Vector2(9.0, 0.0))
	var pickup: float = (_clock() - began) / 1000.0
	if not _builder.is_carrying():
		print("  no carry from a press at %s on %d (lock '%s')" % [at, brick_id,
			_builder.refused_lock])
		_main.set("_dragging_part", false)
		_builder.clear_selection()
		return {}
	var carry: Carry = _builder.carrying
	var out: Dictionary = {"part": str(carry.items[0]["part"]), "carried": carry.count(),
		"pickup_ms": pickup, "move_ms": [], "before_ms": []}
	var trace := PackedStringArray()
	var last_clear: Vector2 = Vector2(-1, -1)
	var clear: int = 0
	var phase: float = n * 0.9
	for m: int in _moves:
		var path := Vector2(_view.size.x * 0.34 * sin(m * 0.11 + phase),
			_view.size.y * 0.28 * sin(m * 0.17 + phase * 0.5))
		var p: Vector2 = at.lerp(_view.get_center() + path, minf(1.0, (m + 1) / 8.0))
		# A move of a part dragged, as Main's handler takes it.
		var t0: int = _clock()
		_verbs.drag_alone(false)
		_main.call("_refresh_preview", p)
		var took: float = (_clock() - t0) / 1000.0
		(out["move_ms"] as Array).append(took)
		if _cross and took > P95_BAR_MS:
			# The same place asked again a pixel off (the hand's own ask kept
			# for the same ray is passed by): what was worked out once.
			var t1: int = _clock()
			_main.call("_refresh_preview", p + Vector2(0.25, 0.0))
			print("  slow move %d: %.2f ms, again %.2f ms" % [m, took, (_clock() - t1) / 1000.0])
			_main.call("_refresh_preview", p)
			_explain = true
		var now: String = "none"
		if carry.is_aimed():
			now = "%s|%d|%s|%s" % [carry._frame.origin, carry.turns, carry.can_place(),
				_builder.get("_hovered")]
			if carry.can_place():
				last_clear = p
				clear += 1
		trace.append(now)
		if _cross:
			_against_before(carry, p, out)
	out["moves"] = _moves
	out["clear"] = clear
	out["trace"] = "\n".join(trace).sha256_text().left(16)
	var end: Vector2 = last_clear if last_clear.x >= 0.0 else at
	_main.call("_refresh_preview", end)
	# Let go of (Main._drop_dragged, as the button comes up).
	_main.call("_drop_dragged", end)
	await _frames(6)
	out["landed"] = _builder.history_depth() != depth
	out["model"] = _model_hash().left(16)
	if out["landed"]:
		_builder.undo()
		await _frames(6)
	out["undone"] = _model_hash() == before
	_check("drag %d: undone, the model is as it was" % (n + 1), out["undone"])
	return out


## The move to [param p] aimed as before perfdrag, beside the one the hand
## just made: frame, room and the part under the pointer the same.
func _against_before(carry: Carry, p: Vector2, out: Dictionary) -> void:
	if carry.is_posed() or carry.is_pinned():
		return
	var camera: CadCamera = _main.get("_camera")
	var origin: Vector3 = camera.ray_origin(p)
	var way: Vector3 = camera.ray_normal(p)
	var t0: int = _clock()
	_pieces = {}
	var before: Array = _aim_before(carry, origin, way)
	(out["before_ms"] as Array).append((_clock() - t0) / 1000.0)
	if _explain:
		_explain = false
		print("    its pieces asked again: %s" % _pieces)
	var now: Array = [carry._frame, carry.can_place(), int(_builder.get("_hovered"))] \
		if carry.is_aimed() else ["none"]
	if before.size() == 1 or now.size() == 1:
		if before.size() != now.size():
			_mismatches += 1
			print("  DIFFERS at %s: before %s, now %s" % [p, before, now])
		return
	if before[0] != now[0] or before[1] != now[1] or before[2] != now[2]:
		_mismatches += 1
		print("  DIFFERS at %s: before %s, now %s" % [p, before, now])


## Carry._aim as it was before perfdrag, from nextgen bea3d54e1, asking
## nothing of what perfdrag made: [frame, room, the part hit], or ["none"].
func _aim_before(carry: Carry, origin: Vector3, direction: Vector3) -> Array:
	var lattice: BrickLattice = _builder.lattice
	var was_free: bool = lattice.hand_free
	lattice.hand_free = true
	var out: Array = _aimed_before(carry, lattice, origin, direction)
	lattice.hand_free = was_free
	return out


func _aimed_before(carry: Carry, lattice: BrickLattice, origin: Vector3,
		direction: Vector3) -> Array:
	var began: int = _clock()
	var hit: BrickLattice.Hit = lattice.raycast(origin, direction)
	_pieces["ray"] = (_clock() - began) / 1000.0
	var target: Vector3
	if hit.is_valid():
		target = BrickLattice.to_ldu(hit.adjacent())
	else:
		var ground := Plane(Vector3.UP, Builder.GROUND_CELL * BrickLattice.CELL)
		var landing: Variant = ground.intersects_ray(origin, direction)
		if landing == null:
			return ["none"]
		target = landing
	var covers: Array = carry._covers_for(_builder)
	var whole: PackedInt32Array = covers[1]
	if whole.is_empty():
		return ["none"]
	var reference: Vector3 = carry._reference
	var at := Vector3(Carry._on_phase(target.x, reference.x), 0.0,
		Carry._on_phase(target.z, reference.z))
	if _builder.snap_across < BrickLattice.STUD - 0.01:
		var step: float = _builder.snap_across
		at = Vector3(reference.x + snappedf(target.x - reference.x, step), 0.0,
			reference.z + snappedf(target.z - reference.z, step))
	if hit.is_valid() and hit.normal.y == 0:
		at = _out_from_before(at, whole, hit, reference)
	var shift := Vector3i(roundi((at.x - reference.x) / BrickLattice.CELL), 0,
		roundi((at.z - reference.z) / BrickLattice.CELL))
	var rise: int = lattice.rise_onto(covers[2], Builder.GROUND_CELL, shift.x, shift.z)
	# What perfdrag made is asked by name: the probe runs on a checkout from
	# before it too, where none of it is.
	if covers.size() > 6 and covers[6] != null:
		var t0: int = _clock()
		var now: int = lattice.call("rise_footing", covers[6], Builder.GROUND_CELL, shift.x, shift.z)
		_pieces["rise"] = (_clock() - t0) / 1000.0
		if now != rise:
			# Which column tops the lattice keeps are not its bricks' (the
			# first thing to suspect where the two differ).
			var f: RefCounted = covers[6]
			var reached: PackedInt32Array = f.call("reached", posmod(shift.x, 20), posmod(shift.z, 20))
			var stale: Array = []
			for n: int in range(0, reached.size(), 3):
				var column := Vector2i(reached[n] + (shift.x - posmod(shift.x, 20)) / 20,
					reached[n + 1] + (shift.z - posmod(shift.z, 20)) / 20)
				var fresh: int = -(1 << 29)
				var here: Variant = lattice._column_bucket.get(column)
				for id: int in (here if here != null else PackedInt64Array()):
					fresh = maxi(fresh, (lattice._bounds[id] as PackedInt32Array)[4])
				if int(lattice.call("_column_top_at", column)) != fresh:
					stale.append(column)
			print("    rise %d, laid out %d, at %s; %d keys of %d; column tops not kept: %s"
				% [rise, now, shift, (f.get("keys") as PackedInt32Array).size() / 5,
				(covers[2] as PackedInt32Array).size() / 6, stale])
	if hit.is_valid() and hit.normal.y == 0 and not _builder.stands_only:
		var level: int = BrickLattice._floor_div(hit.adjacent().y,
			BrickLattice.CELLS_PER_PLATE) * BrickLattice.CELLS_PER_PLATE
		rise = maxi(rise, level - Carry._lowest(whole))
	var resting: Array = []
	var trial: Transform3D = carry._frame_at(Vector3(at.x, rise * BrickLattice.CELL, at.z))
	for k: int in (covers[5] as PackedInt32Array):
		resting.append([str(carry.items[k]["part"]), trial * (carry.items[k]["at"] as Transform3D)])
	var lift: float = _builder.stud_feet_lift(resting)
	if covers.size() > 8:
		var t0: int = _clock()
		var now: float = _builder.call("held_lift", covers[8], trial, carry.items)
		_pieces["lift"] = (_clock() - t0) / 1000.0
		if now != lift:
			print("    lift %.4f, laid out %.4f" % [lift, now])
	if lift > 0.0:
		rise += ceili((lift - 0.01) / BrickLattice.CELL)
	shift.y = rise
	var frame: Transform3D = carry._frame_at(Vector3(at.x, rise * BrickLattice.CELL, at.z))
	# The room test of every box moved, as BrickLattice.collides_moved asked it.
	var joins: Array = [""]
	if carry.lifted:
		var ids: Array = []
		for item: Dictionary in carry.items:
			ids.append(int(item.get("brick", 0)))
		joins = lattice.sections_of(ids)
	elif carry.brought or _builder.copy_group.is_valid():
		joins = [_builder.joins_section(_builder.place_group)]
	lattice.hand_free = carry.lifted
	var meets: bool = false
	var moved: PackedInt32Array = BrickLattice.moved_by(whole, shift)
	for section: String in joins:
		if lattice.collides_boxes(moved, 0, section):
			meets = true
			break
	lattice.hand_free = true
	return [frame, not meets, hit.brick_id]


static func _out_from_before(at: Vector3, whole: PackedInt32Array, hit: BrickLattice.Hit,
		reference: Vector3) -> Vector3:
	var axis: int = 0 if hit.normal.x != 0 else 2
	var way: int = hit.normal.x if axis == 0 else hit.normal.z
	var face: int = hit.adjacent()[axis] if way > 0 else hit.adjacent()[axis] + 1
	var offset: int = roundi((at[axis] - reference[axis]) / BrickLattice.CELL)
	var lo: int = 1 << 30
	var hi: int = -(1 << 30)
	var n: int = 0
	while n < whole.size():
		lo = mini(lo, whole[n + axis] + offset)
		hi = maxi(hi, whole[n + 3 + axis] + offset)
		n += 6
	var past: int = (face - lo) if way > 0 else (hi - face)
	if past <= 0:
		return at
	var studs: int = ceili(float(past) / BrickLattice.CELLS_PER_STUD)
	var out: Vector3 = at
	out[axis] += way * studs * BrickLattice.STUD
	return out


func _model_hash() -> String:
	return _store.to_text(_store.title).sha256_text()


## Until the open's own work is done: its weighing, and the frames after.
func _settled() -> void:
	await _frames(30)
	for _n: int in 1200:
		if not bool(_main.get("_weighing")):
			break
		await process_frame
	await _frames(30)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


## Microseconds of the main thread's own: the clock less the time it stood
## ready with no CPU free (bigmodel_probe's _clock).
func _clock() -> int:
	var now: int = Time.get_ticks_usec()
	if not _own_clock:
		return now
	var file: FileAccess = FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if file == null:
		return now
	return now - int(file.get_line().get_slice(" ", 1)) / 1000


static func _stats(values: Array) -> Dictionary:
	if values.is_empty():
		return {"p50": 0.0, "p95": 0.0, "most": 0.0}
	var sorted: Array = values.duplicate()
	sorted.sort()
	return {"p50": float(sorted[sorted.size() / 2]),
		"p95": float(sorted[mini(sorted.size() - 1, int(ceil(sorted.size() * 0.95)) - 1)]),
		"most": float(sorted.back())}


func _check(what: String, ok: bool) -> void:
	print("  %s: %s" % ["ok" if ok else "FAILED", what])
	if not ok:
		_failures += 1
