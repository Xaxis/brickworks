## hinge_offer: the selection's bar offers Hinge exactly when the joint search
## finds a joint (perfselect, 2026-12-06). The bar asks at every selection
## whether Hinge can be used (Shell's "swing"); that was the whole angle
## (Builder.hinge_angle), 7 to 12 ms of a click on 10030-1, and is now
## Builder.hinge_offered: no part round the selection read when none of it
## has a round, and only whether a round of it turns in another's when one
## does. Nothing about when it is offered may change.
##
##   godot --headless --path . --script src/dev/hinge_offer_probe.gd
##   godot --headless --path . --script src/dev/hinge_offer_probe.gd -- --case=hotel --count=50 --list=FILE
##
## --case= 10030, hotel (10297-1), stepped (6685-1), orthanc (the first
## three when not said). On each,
## [--count] selections (200) drawn by a seeded random, the same in every
## tree: a part on show; a part with a round of any kind (a shaft, a bore, a
## hinge's finger or fork: the parts that can hang from a joint); such a part
## and one to three parts nearest it; and a part and the 20 to 80 nearest it
## (past HINGED_MOST, where Hinge is never offered). Each made the selection
## as a click makes it (selection_changed told), then: Hinge offered
## (Shell.can("swing"), what the bar asks) exactly when the whole angle is
## worked out (hinge_angle() not null), every time; both answers met at
## least five times on each model, or the comparison proves little; and
## what the offer cost beside the angle, said. --list=FILE writes a line a
## selection (its parts and whether Hinge was offered), to set beside the
## same run's in a tree from before the change: the same lines.
## Exits non-zero when a check fails.
extends SceneTree

## Orthanc is asked by name only: 3 of its 200 hang from a joint, too few
## to say much of the offer.
const MODELS: Array = [
	["10030", "res://vendor/omr/files/10030-1.mpd"],
	["hotel", "res://vendor/omr/files/10297-1.mpd"],
	["stepped", "res://vendor/omr/files/6685-1.mpd"],
	["orthanc", "res://models/orthanc.ldr"],
]
## The kinds a round joint is made of (Joints.ROUND_FAMILY), read here so the
## same probe runs in a tree from before the change.
const ROUNDS: Array = ["shaft", "bore", "finger", "fork"]

var _main: Node
var _shell: Shell
var _store: ModelStore
var _world: BrickWorld
var _builder: Builder
var _bar: ModelBar
var _failures: int = 0
var _lines := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	var cases: String = "10030,hotel,stepped"
	var count: int = 200
	var list_to: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			cases = arg.trim_prefix("--case=")
		elif arg.begins_with("--count="):
			count = int(arg.trim_prefix("--count="))
		elif arg.begins_with("--list="):
			list_to = arg.trim_prefix("--list=")
	var asked: PackedStringArray = cases.split(",", false)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://probe_session.json"
	Account._clear()
	Phone._on = 0
	Phone._wide = false
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	root.size = Vector2i(1400, 900)
	await _frames(10)
	_shell = _main.get("_shell")
	_store = _main.get("_store")
	_store.keeps = false
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_bar = _main.get("_bar")
	print("hinge_offer_probe: %d selections a model, %s" % [count, "Builder.hinge_offered"
		if _builder.has_method("hinge_offered") else "a tree before hinge_offered"])
	for n: int in MODELS.size():
		var model: Array = MODELS[n]
		if str(model[0]) in asked:
			await _case(str(model[0]), str(model[1]), count, 20261206 + n)
	if not list_to.is_empty():
		var file := FileAccess.open(list_to, FileAccess.WRITE)
		if file != null:
			file.store_string("\n".join(_lines) + "\n")
			print("hinge_offer_probe: %d lines in %s" % [_lines.size(), list_to])
	print("\nhinge_offer_probe: %d failed" % _failures)
	quit(1 if _failures > 0 else 0)


func _case(tag: String, path: String, count: int, seed_of: int) -> void:
	print("\n%s: %s" % [tag, path.get_file()])
	_main.call("clear_model")
	await _frames(4)
	var opened: Dictionary = await _bar.open_text_with_progress(FileAccess.get_file_as_string(path),
		path.get_file().get_basename())
	_bar.opened.emit(int(opened.get("placed", 0)))
	for _n: int in 3000:
		if not _store.laying:
			break
		await process_frame
	await _frames(20)
	_builder.clear_selection()
	await _frames(4)
	# The parts a click can take, in id order, and those with a round.
	var shown: Array = []
	var rounded: Array = []
	var origin: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id) or _builder.is_ahead(brick.id) or _builder.locked.has(brick.id):
			continue
		shown.append(brick.id)
		origin[brick.id] = brick.transform.origin
		if _has_round(brick.part_id):
			rounded.append(brick.id)
	shown.sort()
	rounded.sort()
	print("  %d parts on show, %d with a round" % [shown.size(), rounded.size()])
	if not _check("%s: parts with a round to ask of (%d)" % [tag, rounded.size()], rounded.size() >= 5):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of
	var same: int = 0
	var offered: int = 0
	var wrong := PackedStringArray()
	var offer_us: int = 0
	var angle_us: int = 0
	var offer_most: float = 0.0
	var angle_most: float = 0.0
	var slowest: Array = []
	for n: int in count:
		var roll: float = rng.randf()
		var kind: String
		var ids: Array = []
		if roll < 0.25:
			kind = "one"
			ids = [shown[rng.randi_range(0, shown.size() - 1)]]
		elif roll < 0.60:
			kind = "round"
			ids = [rounded[rng.randi_range(0, rounded.size() - 1)]]
		elif roll < 0.85:
			kind = "round+near"
			var first: int = rounded[rng.randi_range(0, rounded.size() - 1)]
			ids = _nearest(first, shown, origin, rng.randi_range(1, 3))
		else:
			kind = "group"
			var first: int = shown[rng.randi_range(0, shown.size() - 1)]
			ids = _nearest(first, shown, origin, rng.randi_range(20, 80))
		_select(ids)
		var t0: int = Time.get_ticks_usec()
		var offers: bool = _shell.can("swing")
		var t1: int = Time.get_ticks_usec()
		var angle: Variant = _builder.hinge_angle()
		var t2: int = Time.get_ticks_usec()
		offer_us += t1 - t0
		angle_us += t2 - t1
		offer_most = maxf(offer_most, (t1 - t0) / 1000.0)
		angle_most = maxf(angle_most, (t2 - t1) / 1000.0)
		slowest.append([(t1 - t0) / 1000.0, "%s of %d %.1f (the angle %.1f)" % [kind,
			_builder.selection.size(), (t1 - t0) / 1000.0, (t2 - t1) / 1000.0]])
		var whole: bool = angle != null
		if offers == whole:
			same += 1
		else:
			wrong.append("#%d %s %s offered %s, angle %s" % [n, kind, _said(ids), offers, angle])
		if offers:
			offered += 1
		_lines.append("%s %d %s %s %s" % [tag, n, kind, _said(_builder.selection.keys()), "hinge" if offers
			else "-"])
		if n % 20 == 19:
			await process_frame
	_builder.clear_selection()
	await _frames(4)
	_check("%s: Hinge offered exactly when the angle is worked out, %d of %d (offered %d)%s" % [tag, same,
		count, offered, "" if wrong.is_empty() else ": " + "; ".join(wrong.slice(0, 6))], same == count)
	_check("%s: both answers met at least five times (offered %d, not %d)" % [tag, offered,
		count - offered], offered >= 5 and count - offered >= 5)
	print("    %s: the offer %.1f ms in all (the most %.2f), the angle %.1f ms (the most %.2f)" % [tag,
		offer_us / 1000.0, offer_most, angle_us / 1000.0, angle_most])
	slowest.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var said := PackedStringArray()
	for one: Array in slowest.slice(0, 5):
		said.append(str(one[1]))
	print("    %s: the slowest offers, ms: %s" % [tag, "; ".join(said)])


## [param first] and the [param more] parts on show nearest it, by where
## each stands.
func _nearest(first: int, shown: Array, origin: Dictionary, more: int) -> Array:
	var at: Vector3 = origin[first]
	var by: Array = []
	for id: int in shown:
		if id != first:
			by.append([at.distance_squared_to(origin[id]), id])
	by.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = [first]
	for n: int in mini(more, by.size()):
		out.append(by[n][1])
	return out


## The selection made [param ids], as a click makes it: every panel told.
func _select(ids: Array) -> void:
	_builder.selection.clear()
	for id: int in ids:
		_builder.selection[id] = true
	_builder.selection_changed.emit(_builder.selection.size())


func _has_round(part_id: String) -> bool:
	var mesh: Lbm.PartMesh = _shell.library.mesh_for(part_id)
	if mesh == null:
		return false
	for connector: Lbm.Connector in mesh.connectors:
		if connector.kind in ROUNDS:
			return true
	return false


static func _said(ids: Array) -> String:
	var sorted: Array = ids.duplicate()
	sorted.sort()
	var head: Array = sorted.slice(0, 4)
	return "%s%s" % [",".join(head.map(func(id: Variant) -> String: return str(id))),
		"" if sorted.size() <= 4 else "+%d" % (sorted.size() - 4)]


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
