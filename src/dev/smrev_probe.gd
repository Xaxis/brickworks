## smrev: an independent review's attacks on Simple round 2 (simplemore2: a hold
## on a placed part opens More like this and a tap swaps it in place; the same
## hold then a drag lifts it with what stands on it, Copy copies that stack).
## Each attack runs on pre261 too, where there is no hold: a press held as
## long, then the same drag (Simple's plain move), and Full's own Replace where
## a swap is asked, so what the branch adds is told from what is live.
##
##   godot --path . --resolution 390x844 --script src/dev/smrev_probe.gd
##   godot --headless --path . --script src/dev/smrev_probe.gd -- --headless-ok
##   tools/probe.sh smrev_probe -- --headless-ok --case=under,snot
##   PROBE_SIZE=390x844 tools/probe.sh smrev_probe -- --case=time,look --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh smrev_probe -- --desktop --case=time,look --pictures=DIR
##
## --case= (all but time and look when not said):
##   under    a 1 x 4 on a post, a 1 x 1 hanging under its far end: swapped
##            for a 1 x 2, is the 1 x 1 left held by nothing?
##   snot     a 1 x 1 with a stud on its side, a plate on that stud (Full's):
##            swapped for a plain 1 x 1, is the plate left held by nothing?
##   sticker  a sticker on a 1 x 4's side: swapped for a 1 x 2, and the 1 x 4
##            lifted away; how much of the sticker lies on a part after
##   file     someone else's file (comments, STEP, a part with a step, CRLF)
##            opened: a swap, a stack lifted, a stack copied, each undone,
##            saved after each; the bytes against the file and Full's save
##   turned   a 1 x 4 turned a quarter: swapped for a 1 x 6, its turn kept
##   copy     a stack of three, colours and steps of their own, lifted and
##            copied: the copy whole, the original as it was, one Undo each
##   cancel   a held stack let go of every way: a second finger, Escape,
##            Ctrl+Z, a switch to Full, the window resized, another
##            language, each held still and mid-drag: no part lost, doubled,
##            drawn lifted or moved
##   autosave the working model written while a stack is held and mid-lift:
##            each part once, where it stands
##   bridge   a 2 x 4 across two posts with a 1 x 2 on it: a post lifted
##            alone, the bridge lifted with the 1 x 2
##   hinge    a hinge (3937 + 3938) on a 2 x 4: the 2 x 4 lifted, all three
##   family   every family member (14 at most) swapped in for a 1 x 4 brick,
##            a 1 x 4 plate and a 2 x 2 slope with parts on, under and
##            beside: colour, step, group kept, nothing else moved, nothing
##            left in the air, one Undo the exact text; a refusal no change
##   plates   a 1 x 4 plate alone, under a brick, beside a plate, on the
##            plate: swapped for a 1 x 6 and a 1 x 2 plate, or why not
##   assembly a part in a sub-assembly, a part turned 45: swapped or refused
##   minifig  a minifig on a brick: a hold on its torso, head and hips
##   edge     a held stack dragged off the screen and let go there
##   sideplain the 2 x 4 under an 87087 with a plate on its side: a hold's
##            drag and a plain one; is the plate left in the air?
##   time     (a window) Orthanc: a hold on three parts; a 40-high stack held
##            and lifted: frames over 16.7 ms and the longest
##   holdcost (a window) the hold's long frame on a 40-high stack, piece
##            by piece: riders, left_alone, the choice, the drawing
##   look     (a window) pictures of the tray, the round buttons, the line
##            and More like this
## Exits non-zero when a check fails.
extends "res://src/dev/simplemore_probe.gd"

## Longer than SimpleMore.HOLD_MS (480): pre261 is pressed as long.
const HOLD_WAIT_MS := 800
const STICKER := "003667b"

var _t0 := Transform3D()
var _long := Vector3.RIGHT
var _plate_top: float = 0.0
## Whether this tree has the hold (simplemore2), or is pre261.
var _branch: bool = false


func _probe_name() -> String:
	return "smrev_probe"


func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _run() -> void:
	if not await _start("under,snot,sticker,file,turned,copy,cancel,autosave,bridge,hinge,family,plates,assembly,minifig,edge,sideplain"):
		return
	_branch = _simple.has_method("more_swap")
	print("smrev: %s" % ("simplemore2: the hold and the swap" if _branch
		else "pre261: no hold (a press held as long, then the drag; Full's Replace for a swap)"))
	for one: String in ["under", "snot", "sticker", "file", "turned", "copy", "cancel", "autosave", "bridge",
			"hinge", "family", "plates", "assembly", "minifig", "edge", "sideplain", "time", "holdcost", "look"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"under":
				await _case_under()
			"snot":
				await _case_snot()
			"sticker":
				await _case_sticker()
			"file":
				await _case_file()
			"turned":
				await _case_turned()
			"copy":
				await _case_copy()
			"cancel":
				await _case_cancel()
			"autosave":
				await _case_autosave()
			"bridge":
				await _case_bridge()
			"hinge":
				await _case_hinge()
			"family":
				await _case_family()
			"plates":
				await _case_plates()
			"assembly":
				await _case_assembly()
			"minifig":
				await _case_minifig()
			"edge":
				await _case_edge()
			"sideplain":
				await _case_sideplain()
			"time":
				await _case_time()
			"holdcost":
				await _case_holdcost()
			"look":
				await _case_look()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


# -- scenes ------------------------------------------------------------------------------


## A [param part] put by the tray on the plate to lay scenes from, then taken
## off: its place, the plate's top and its long way kept.
func _base(part: String = "3001") -> bool:
	await _fresh()
	var at: Vector2 = _base_point(0.0, 0.1)
	_simple.call("_take", part)
	_simple.call("_drop_from_tray", at, at)
	await _frames(3)
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	var a: int = int(put[0]) if not put.is_empty() else 0
	await _seat_done()
	if a == 0:
		_check("a %s put on the plate to lay the scene from" % part, false)
		return false
	_t0 = _world.get_brick(a).transform
	var box: AABB = _box_of(a)
	_plate_top = box.position.y
	_long = Vector3.RIGHT if box.size.x > box.size.z else Vector3.BACK
	_builder.clear_selection()
	_builder.select_brick(a, false)
	_builder.remove_selection()
	await _frames(2)
	return true


## [param part] laid with the base's turn, [param along] LDU along its long
## way, [param up] bricks (24 LDU) over the plate, [param across] LDU across.
func _lay(part: String, colour: int, along: float, up: float, across: float = 0.0) -> int:
	var side: Vector3 = Vector3.BACK if _long == Vector3.RIGHT else Vector3.RIGHT
	return _builder.put_part(part, colour, Transform3D(_t0.basis,
		_t0.origin + _long * along + side * across + Vector3.UP * 24.0 * up))


func _side() -> Vector3:
	return Vector3.BACK if _long == Vector3.RIGHT else Vector3.RIGHT


func _laid() -> void:
	_builder.forget_history()
	_builder.clear_selection()
	await _frames(3)
	_say_nothing()


## A point on the screen where a finger lands on [param id] itself.
func _point_on_part(id: int) -> Vector2:
	var room: Rect2 = (_simple.call("model_room", root.get_visible_rect()) as Rect2).grow(-Phone.px(root, 20.0))
	var box: AABB = _box_of(id)
	var c: Vector3 = box.get_center()
	var spots: Array = [Vector3(c.x, box.end.y, c.z), c]
	for f: float in [0.5, 0.3, 0.7]:
		for h: float in [0.5, 0.3, 0.7]:
			var y: float = box.position.y + box.size.y * h
			spots.append(Vector3(box.position.x + box.size.x * f, y, box.end.z))
			spots.append(Vector3(box.end.x, y, box.position.z + box.size.z * f))
			spots.append(Vector3(box.position.x, y, box.position.z + box.size.z * f))
			spots.append(Vector3(box.position.x + box.size.x * f, y, box.position.z))
	for spot: Vector3 in spots:
		var at: Vector2 = _camera.unproject_position(spot)
		if room.has_point(at) and _verbs.brick_at(at) == id:
			return at
	return Vector2.INF


# -- fingers -----------------------------------------------------------------------------


func _down(at: Vector2) -> void:
	if _headless():
		_simple.call("_press", at, 0)
	elif _desktop:
		_mouse_move(at)
		await process_frame
		_mouse(at, true)
	else:
		_touch(0, at, true)


func _up(at: Vector2) -> void:
	if _headless():
		_simple.call("_release", at)
	elif _desktop:
		_mouse(at, false)
	else:
		_touch(0, at, false)
	await _frames(4)


func _move(at: Vector2, was: Vector2) -> void:
	if _headless():
		_simple.call("_drag", at)
	elif _desktop:
		_mouse_move(at)
	else:
		_drag(0, at, at - was)


## Down on [param id] and held still past a hold: Simple's hold taken (the
## branch), or as long pressed (pre261). Where, or INF with no point on it.
func _hold(id: int) -> Vector2:
	var at: Vector2 = _point_on_part(id)
	if at.x == INF:
		_note2("no point on part %d to hold" % id)
		return at
	await _down(at)
	var from: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < HOLD_WAIT_MS:
		await process_frame
	await _frames(2)
	return at


## The finger moved from [param from] toward [param to] over [param steps]
## of [param of] steps, not let go.
func _drag_part(from: Vector2, to: Vector2, steps: int, of: int = 16) -> Vector2:
	var was: Vector2 = from
	var now: Vector2 = from
	for n: int in steps:
		now = from.lerp(to, smoothstep(0.0, 1.0, float(n + 1) / of))
		_move(now, was)
		was = now
		await process_frame
	return now


func _lift_to() -> Vector2:
	return _base_point(-0.45, 0.45) + Vector2(0, Phone.px(root, float(_simple.get("lift_points"))))


## Held on [param id], dragged to [param to] and let go: Simple's lift.
func _hold_drag(id: int, to: Vector2) -> bool:
	var at: Vector2 = await _hold(id)
	if at.x == INF:
		return false
	var end: Vector2 = await _drag_part(at, to, 16)
	await _frames(2)
	await _up(end)
	await _seat_done()
	return true


## The branch: held on [param id] and let go there, More like this opened, and
## [param part] taken from it as a tap does; what it said ("" swapped).
## pre261: Full's own Replace of [param id] for [param part].
func _swap(id: int, part: String) -> String:
	if not _branch:
		_builder.clear_selection()
		_builder.select_brick(id, false)
		var done: Vector2i = _builder.replace_selection(part)
		await _frames(3)
		return "" if done.x > 0 else "refused (Full's Replace)"
	var at: Vector2 = await _hold(id)
	if at.x == INF:
		return "(no point to hold)"
	await _up(at)
	var sheet: SimpleMore = _sheet()
	if not sheet.is_open() or str(sheet.get("like")).is_empty():
		return "(More like this did not open: open %s)" % str(sheet.is_open())
	await _await_order()
	var ok: bool = bool(sheet.call("take", part))
	await _frames(4)
	await _seat_done()
	var said: String = str(sheet.get("refused_why"))
	if sheet.is_open():
		sheet.close()
		await _frames(2)
	return "" if ok else "refused: " + said


# -- what holds a part ----------------------------------------------------------------


## Every part but the plate as part, colour, place, step, group and unit,
## sorted: two models alike part for part.
func _sig() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var t: Transform3D = brick.transform
		out.append("%s %d %s %s %s %s %d [%s] [%s]" % [brick.part_id, brick.color_code,
			str(t.origin.snapped(Vector3.ONE * 0.01)), str(t.basis.x.snapped(Vector3.ONE * 0.001)),
			str(t.basis.y.snapped(Vector3.ONE * 0.001)), str(t.basis.z.snapped(Vector3.ONE * 0.001)),
			brick.step, brick.group, brick.unit])
	out.sort()
	return out


## What holds [param id] up: what it is joined to (SelectBy, side studs too),
## and what its foot rests on, the plate too. Empty: held by nothing.
func _held_by(id: int) -> Array:
	var lattice: BrickLattice = _builder.lattice
	var found: Array = SelectBy.connected(_world, lattice, [id], _store.scenery, 50)
	found.erase(id)
	var boxes: PackedInt32Array = lattice.boxes_of(id)
	if not boxes.is_empty():
		for under: int in lattice.blockers_boxes(Carry._slab(boxes, false), id):
			if not found.has(under):
				found.append(under)
	return found


## How much of the sticker [param id] lies on a part: the share of the points
## behind it (Stickers.behind) inside some other part's box.
func _sticker_on(id: int) -> float:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	var film: Lbm.PartMesh = _library.mesh_for(STICKER)
	if brick == null or film == null:
		return -1.0
	var stickers: GDScript = Later.script(&"Stickers")
	var points: Array = stickers.behind(brick.transform, film.bounds)
	var parts: Array = []
	for other: BrickWorld.Brick in _world.bricks():
		if other.id == id:
			continue
		var mesh: Lbm.PartMesh = _library.mesh_for(other.part_id)
		if mesh != null:
			parts.append([other.id, other.transform, mesh.bounds])
	var on: Array = stickers.lies_on(brick.transform, film.bounds, parts, id)
	var most: int = 0
	for one: Array in on:
		most = maxi(most, int(one[1]))
	return float(most) / maxf(points.size(), 1.0)


func _depth() -> int:
	return _builder.history_depth()


# -- under: a part hanging under the part swapped ---------------------------------------


func _case_under() -> void:
	if not await _base("3001"):
		return
	# A post two bricks high, a 1 x 4 on it reaching two studs past it, and a
	# 1 x 1 under the 1 x 4's far end, a brick over the plate: it hangs.
	var p1: int = _lay("3003", 71, 0.0, 0.0)
	var p2: int = _lay("3003", 71, 0.0, 1.0)
	var a: int = _lay("3010", 4, 20.0, 2.0, -10.0)
	var c: int = _lay("3005", 14, 50.0, 1.0, -10.0)
	await _laid()
	if not _check("laid: a post of two 2 x 2s, a 1 x 4 on it, a 1 x 1 hanging under its end (%d %d %d %d); the 1 x 1 held by %s"
			% [p1, p2, a, c, str(_held_by(c))], p1 != 0 and p2 != 0 and a != 0 and c != 0 and _held_by(c).has(a)):
		return
	var text: String = _text()
	var depth: int = _depth()
	var why: String = await _swap(a, "3004")
	var now: Array = _held_by(c)
	_note2("1 x 4 -> 1 x 2: %s; the 1 x 1 now held by %s" % ["swapped" if why.is_empty() else why, str(now)])
	_check("%s: a swap of the 1 x 4 for a 1 x 2 leaves the 1 x 1 under its end held (held by %s, %s)" % [
		"Simple's swap" if _branch else "Full's Replace (pre261)", str(now),
		"swapped" if why.is_empty() else why], not why.is_empty() or not now.is_empty())
	if why.is_empty():
		await _undo_back(text, depth, "the swap")
	# A 1 x 6 for it covers the 1 x 1: the swap it should allow.
	why = await _swap(_brick_of("3010", 4), "3009")
	_check("...a 1 x 6 for it, which still covers the 1 x 1: %s (held by %s)" % ["swapped" if why.is_empty() else why,
		str(_held_by(c))], why.is_empty() and not _held_by(c).is_empty())
	if why.is_empty():
		await _undo_back(text, depth, "the 1 x 6's swap")


## One Undo, and the model's text as [param text] again, the history as deep.
func _undo_back(text: String, depth: int, what: String) -> void:
	_builder.clear_selection()
	if not await _press_button("undo"):
		_note2("(Undo's button not shown: Builder.undo)")
		_builder.undo()
	await _frames(4)
	await _seat_done()
	var same: bool = _text() == text
	_check("...one Undo of %s: the model's text as before, byte for byte (depth %d, was %d)" % [what, _depth(), depth],
		same and _depth() == depth)
	if not same:
		_diff_note(text, _text())


func _diff_note(was: String, now: String) -> void:
	var a: PackedStringArray = was.split("\n")
	var b: PackedStringArray = now.split("\n")
	var shown: int = 0
	for n: int in maxi(a.size(), b.size()):
		var x: String = a[n] if n < a.size() else "(none)"
		var y: String = b[n] if n < b.size() else "(none)"
		if x != y:
			_note2("line %d: %s  ->  %s" % [n + 1, x.strip_edges(), y.strip_edges()])
			shown += 1
			if shown >= 8:
				break


func _brick_of(part: String, colour: int) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part and brick.color_code == colour and not _store.scenery.has(brick.id):
			return brick.id
	return 0


# -- snot: a plate on a side stud of the part swapped ------------------------------------


func _case_snot() -> void:
	await _fresh()
	var assistant: Node = _main.get("_assistant")
	var ids: Array = []
	for raw: Dictionary in [{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
			{"part": "87087", "color": 1, "x": 0, "y": 3, "z": 0, "rot": 0},
			{"part": "3024", "color": 15, "x": 0, "y": 3.5, "z": 1, "face": "+z", "rot": 0}]:
		var mesh: Lbm.PartMesh = _library.mesh_for(str(raw["part"]))
		var at: Transform3D = assistant.call("_transform", Assistant.Placement.from_dict(raw), mesh)
		ids.append(_builder.put_part(str(raw["part"]), int(raw["color"]), at))
	await _laid()
	var post: int = int(ids[1])
	var side: int = int(ids[2])
	if not _check("laid: a 1 x 1 plate on its side on an 87087's side stud (%s); the plate held by %s" % [str(ids),
			str(_held_by(side))], not ids.has(0) and _held_by(side).has(post)):
		return
	var text: String = _text()
	var depth: int = _depth()
	var why: String = await _swap(post, "3005")
	var now: Array = _held_by(side)
	_check("%s: a swap of the 87087 for a plain 1 x 1 leaves the plate on its side stud held (held by %s, %s)" % [
		"Simple's swap" if _branch else "Full's Replace (pre261)", str(now), "swapped" if why.is_empty() else why],
		not why.is_empty() or not now.is_empty())
	if why.is_empty():
		await _undo_back(text, depth, "the swap")


# -- sticker -------------------------------------------------------------------------------


func _case_sticker() -> void:
	if not await _base("3001"):
		return
	var a: int = _lay("3010", 4, 0.0, 0.0)
	var stickers: GDScript = Later.script(&"Stickers")
	var box: AABB = _box_of(a)
	var origin: Vector3 = box.get_center() + _side() * 60.0
	var face: RefCounted = stickers.face_at(_world, _library, origin, -_side(), false, Vector3.UP)
	var s: int = stickers.stick(_builder, STICKER, face, 15) if face != null else 0
	await _laid()
	if not _check("laid: a 1 x 4 with a sticker on its side (%d, %d; %.0f%% of it on the 1 x 4; Simple: \"%s\")" % [a, s,
			_sticker_on(s) * 100.0, str(_simple.call("left_alone", s))], a != 0 and s != 0 and _sticker_on(s) > 0.9):
		return
	var text: String = _text()
	var depth: int = _depth()
	var why: String = await _swap(a, "3004")
	var on: float = _sticker_on(s)
	_note2("1 x 4 with a sticker -> 1 x 2: %s; the sticker %.0f%% on a part" % ["swapped" if why.is_empty() else why,
		on * 100.0])
	_check("%s: a swap of the 1 x 4 under a sticker for a 1 x 2 leaves the sticker on a part (%.0f%% of it, %s)" % [
		"Simple's swap" if _branch else "Full's Replace (pre261)", on * 100.0, "swapped" if why.is_empty() else why],
		not why.is_empty() or on > 0.9)
	if why.is_empty():
		await _undo_back(text, depth, "the swap")
	# Lifted away: by a hold (the branch) or a press as long (pre261).
	var beam: int = _brick_of("3010", 4)
	var stood: Transform3D = _world.get_brick(beam).transform if beam != 0 else Transform3D()
	var lifted: bool = beam != 0 and await _hold_drag(beam, _lift_to())
	on = _sticker_on(s)
	var moved: bool = beam != 0 and _world.get_brick(beam) != null \
		and not _world.get_brick(beam).transform.is_equal_approx(stood)
	_check("%s: the 1 x 4 lifted away takes its sticker, or leaves none in the air (moved %s; the sticker %.0f%% on a part)"
		% ["the hold's lift" if _branch else "Simple's move (pre261)", str(moved), on * 100.0],
		lifted and (not moved or on > 0.9))
	if moved:
		await _undo_back(text, depth, "the lift")


# -- file: someone else's file -----------------------------------------------------------


func _case_file() -> void:
	if not await _base("3001"):
		return
	var bottom: int = _lay("3001", 4, 0.0, 0.0)
	_lay("3001", 1, 0.0, 1.0)
	_lay("3003", 14, 0.0, 2.0)
	var beam: int = _lay("3010", 2, 0.0, 0.0, 70.0)
	_lay("3004", 15, 0.0, 1.0, 70.0)
	await _laid()
	if not _check("laid: a stack of three and a 1 x 4 with a 1 x 2 on it (%d %d)" % [bottom, beam], bottom != 0 and beam != 0):
		return
	# Written as someone else's: their header, a note, a STEP between the
	# parts, upper-case names and CRLF ends.
	var mine: String = ProjectSettings.globalize_path("user://smrev_mine.ldr")
	_main.call("save_model", mine)
	var lines: PackedStringArray = FileAccess.get_file_as_string(mine).replace("\r", "").split("\n")
	var out: PackedStringArray = ["0 Someone's model", "0 Name: someone.ldr", "0 Author: Somebody Else",
		"0 // their note, kept as it was", ""]
	var parts: int = 0
	for line: String in lines:
		var words: PackedStringArray = line.strip_edges().split(" ", false)
		if words.size() >= 15 and words[0] == "1":
			out.append(line.strip_edges().replace(".dat", ".DAT"))
			parts += 1
			if parts == 2:
				out.append("0 STEP")
				out.append("0 // a second step")
	out.append("0 STEP")
	out.append("")
	var theirs: String = ProjectSettings.globalize_path("user://smrev_theirs.ldr")
	var file := FileAccess.open(theirs, FileAccess.WRITE)
	file.store_string("\r\n".join(out))
	file.close()
	var original: PackedByteArray = FileAccess.get_file_as_bytes(theirs)
	if not _check("their file opened in Simple (%d parts)" % parts, await _open(theirs) and parts == 5):
		return
	await _frames(10)
	var saved: String = ProjectSettings.globalize_path("user://smrev_saved.ldr")
	_main.call("save_model", saved)
	var as_opened: PackedByteArray = FileAccess.get_file_as_bytes(saved)
	_note2("opened and saved with no edit: %s their bytes (%d, %d)" % ["the same as" if as_opened == original
		else "NOT", as_opened.size(), original.size()])
	var text: String = _text()
	var depth: int = _depth()
	# A swap of the 1 x 4 (under a 1 x 2) for a 1 x 6.
	var why: String = await _swap(_brick_of("3010", 2), "3009")
	_main.call("save_model", saved)
	var after: String = FileAccess.get_file_as_string(saved)
	var changed: Array = _lines_changed(FileAccess.get_file_as_string(theirs), after)
	_check("the 1 x 4 swapped for a 1 x 6 (%s): their file changed on that line alone (%s)" % [
		"swapped" if why.is_empty() else why, str(changed)], why.is_empty() and changed.size() == 1
		and str(changed[0]).to_lower().contains("3009.dat"))
	if why.is_empty():
		await _undo_back(text, depth, "the swap")
		_main.call("save_model", saved)
		_check("...saved after the Undo: their bytes (or the no-edit save's)",
			FileAccess.get_file_as_bytes(saved) == as_opened)
	# The stack lifted by its bottom and laid elsewhere, then copied.
	if not await _hold_drag(_brick_of("3001", 4), _lift_to()):
		_check("the stack's bottom held and dragged", false)
		return
	var moved_text: String = _text()
	_main.call("save_model", saved)
	changed = _lines_changed(FileAccess.get_file_as_string(theirs), FileAccess.get_file_as_string(saved))
	_note2("lifted: %d lines changed (%s): %s" % [changed.size(), "the stack's three" if _branch else
		"pre261 moves the same", str(changed)])
	_check("the stack lifted: only its three lines changed, nothing else (%d)" % changed.size(), changed.size() == 3)
	var selected: int = _builder.selection.size()
	if await _press_button("copy"):
		await _seat_done()
		var copied: int = _sig().size() - 5
		_note2("copied: %d parts copied (%d chosen after the lift)" % [copied, selected])
		_check("Copy after the lift: %s copied, nothing else changed" % ("the three" if _branch else "the part moved"),
			copied == (3 if _branch else 1))
		await _undo_back(moved_text, depth + 1, "the copy")
	await _undo_back(text, depth, "the lift")
	_main.call("save_model", saved)
	_check("saved after both Undos: their bytes (or the no-edit save's)", FileAccess.get_file_as_bytes(saved) == as_opened)
	# A swap and a lift kept, saved in Simple, opened in Full, saved there.
	await _swap(_brick_of("3010", 2), "3009")
	await _hold_drag(_brick_of("3001", 4), _lift_to())
	var simple_file: String = ProjectSettings.globalize_path("user://smrev_simple.ldr")
	_main.call("save_model", simple_file)
	_main.call("use_controls", &"full")
	await _frames(6)
	await _open(simple_file)
	var full_file: String = ProjectSettings.globalize_path("user://smrev_full.ldr")
	_main.call("save_model", full_file)
	_check("a swap and a lift saved in Simple, opened in Full and saved there: the same bytes (%d, %d)" % [
		FileAccess.get_file_as_bytes(simple_file).size(), FileAccess.get_file_as_bytes(full_file).size()],
		FileAccess.get_file_as_bytes(simple_file) == FileAccess.get_file_as_bytes(full_file))
	_main.call("use_controls", &"simple")
	await _frames(6)


## The lines of [param after] that differ from [param before]'s, CR dropped.
func _lines_changed(before: String, after: String) -> Array:
	var a: PackedStringArray = before.replace("\r", "").split("\n")
	var b: PackedStringArray = after.replace("\r", "").split("\n")
	var out: Array = []
	for n: int in maxi(a.size(), b.size()):
		var x: String = a[n] if n < a.size() else ""
		var y: String = b[n] if n < b.size() else ""
		if x != y:
			out.append(y if not y.is_empty() else "-" + x)
	return out


# -- turned --------------------------------------------------------------------------------


func _case_turned() -> void:
	if not await _base("3001"):
		return
	var a: int = _builder.put_part("3010", 1, Transform3D(Basis(Vector3.UP, PI * 0.5) * _t0.basis,
		_t0.origin + _long * 10.0))
	await _laid()
	if not _check("laid: a 1 x 4 turned a quarter (%d)" % a, a != 0):
		return
	var was: Basis = _world.get_brick(a).transform.basis
	var text: String = _text()
	var depth: int = _depth()
	var why: String = await _swap(a, "3009")
	var now: int = _brick_of("3009", 1)
	_check("swapped for a 1 x 6 (%s): turned as the 1 x 4 was, its colour kept" % ("" if why.is_empty() else why),
		why.is_empty() and now != 0 and _world.get_brick(now).transform.basis.is_equal_approx(was))
	if why.is_empty():
		await _undo_back(text, depth, "the swap")


# -- copy: a stack with steps and colours of its own --------------------------------------


func _case_copy() -> void:
	if not await _base("3001"):
		return
	var ids: Array = [_lay("3001", 4, 0.0, 0.0), _lay("3001", 1, 0.0, 1.0), _lay("3003", 14, 0.0, 2.0)]
	var other: int = _lay("3010", 2, 0.0, 0.0, 70.0)
	for n: int in 3:
		_world.get_brick(int(ids[n])).step = n
	_world.get_brick(other).step = 1
	await _laid()
	var text: String = _text()
	var depth: int = _depth()
	var before: Dictionary = {}
	for id: int in ids:
		var b: BrickWorld.Brick = _world.get_brick(id)
		before[id] = [b.part_id, b.color_code, b.step, b.transform]
	if not await _hold_drag(int(ids[0]), _lift_to()):
		_check("the stack's bottom held and dragged", false)
		return
	var offsets: Array = []
	for id: int in ids:
		var b: BrickWorld.Brick = _world.get_brick(id)
		offsets.append(b.transform.origin - (before[id][3] as Transform3D).origin)
	var together: bool = offsets.all(func(o: Variant) -> bool: return (o as Vector3).is_equal_approx(offsets[0]))
	_check("lifted: the three moved together (%s), steps and colours kept" % str(offsets[0]), together
		and (offsets[0] as Vector3).length() > 1.0 and ids.all(func(id: Variant) -> bool:
			var b: BrickWorld.Brick = _world.get_brick(int(id))
			return b.step == int(before[id][2]) and b.color_code == int(before[id][1])))
	var moved_text: String = _text()
	var moved_sig: Array = _sig()
	var chosen: Array = _builder.selection.keys()
	chosen.sort()
	_note2("chosen after the lift: %s (the three: %s)" % [str(chosen), str(ids)])
	var all_before: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		all_before[brick.id] = true
	if not await _press_button("copy"):
		_check("Copy shown", false)
		return
	await _seat_done()
	var made: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not all_before.has(brick.id):
			made.append(brick.id)
	var want: int = 3 if _branch else 1
	var whole: bool = made.size() == want
	# Each copy a part of the three, its colour, and the copies placed as the
	# three are to each other.
	var made_sig: Array = []
	for id: int in made:
		var b: BrickWorld.Brick = _world.get_brick(id)
		made_sig.append("%s %d step %d group [%s]" % [b.part_id, b.color_code, b.step, b.group])
	made_sig.sort()
	var src_sig: Array = []
	for id: int in (ids if _branch else [int(ids[0])]):
		var b: BrickWorld.Brick = _world.get_brick(int(id))
		src_sig.append("%s %d step %d group [%s]" % [b.part_id, b.color_code, b.step, b.group])
	src_sig.sort()
	var originals: Array = _sig()
	for id: int in made:
		var b: BrickWorld.Brick = _world.get_brick(id)
		var t: Transform3D = b.transform
		originals.erase("%s %d %s %s %s %s %d [%s] [%s]" % [b.part_id, b.color_code,
			str(t.origin.snapped(Vector3.ONE * 0.01)), str(t.basis.x.snapped(Vector3.ONE * 0.001)),
			str(t.basis.y.snapped(Vector3.ONE * 0.001)), str(t.basis.z.snapped(Vector3.ONE * 0.001)),
			b.step, b.group, b.unit])
	_note2("copies: %s; of: %s" % [str(made_sig), str(src_sig)])
	_check("Copy: %d made (%s), each part and colour of the stack's%s" % [made.size(), "the three" if _branch
		else "pre261 copies the part moved", ""], whole and made_sig.map(func(s: Variant) -> String:
			return str(s).get_slice(" step", 0)) == src_sig.map(func(s: Variant) -> String:
			return str(s).get_slice(" step", 0)))
	_note2("the copies' steps %s, the stack's %s" % [str(made_sig.map(func(s: Variant) -> String:
		return str(s).get_slice("step ", 1))), str(src_sig.map(func(s: Variant) -> String:
		return str(s).get_slice("step ", 1)))])
	_check("...the original stack and the rest as they were", originals == moved_sig)
	if made.size() > 1:
		var held: bool = true
		for id: int in made:
			if _held_by(id).is_empty():
				held = false
		_check("...no copy held by nothing", held)
	await _undo_back(moved_text, depth + 1, "the copy")
	await _undo_back(text, depth, "the lift")


# -- cancel: a held stack let go of every way -------------------------------------------


## A three-high stack, the 2 x 4's under a 1 x 1 laid last by hand (so Undo
## has a step to take): its ids [bottom, middle, top].
func _stack() -> Array:
	if not await _base("3001"):
		return []
	var ids: Array = [_lay("3001", 4, 0.0, 0.0), _lay("3001", 1, 0.0, 1.0), _lay("3003", 14, 0.0, 2.0)]
	_lay("3010", 2, 0.0, 0.0, 70.0)
	await _laid()
	return ids


func _case_cancel() -> void:
	for how: String in ["second", "escape", "ctrlz", "full", "resize", "language", "button_undo"]:
		for when: String in ["held", "dragged"]:
			await _cancel_one(how, when)


func _cancel_one(how: String, when: String) -> void:
	var ids: Array = await _stack()
	if ids.is_empty() or ids.has(0):
		_check("%s %s: the stack laid" % [how, when], false)
		return
	# A step of the person's to undo: the far 1 x 4 painted.
	_builder.clear_selection()
	_builder.select_brick(_brick_of("3010", 2), false)
	_builder.paint_selection(25)
	_builder.clear_selection()
	await _frames(3)
	var text: String = _text()
	var sig: Array = _sig()
	var depth: int = _depth()
	var at: Vector2 = await _hold(int(ids[0]))
	if at.x == INF:
		_check("%s %s: held" % [how, when], false)
		return
	var hold_drawn: int = _world.drawn_ids().size()
	var end: Vector2 = at
	if when == "dragged":
		end = await _drag_part(at, _lift_to(), 8)
	var undone: bool = false
	match how:
		"second":
			if _headless():
				_simple.call("_second_finger")
			else:
				_touch(1, end + Vector2(80, 0), true)
			await _frames(3)
		"escape":
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.physical_keycode = KEY_ESCAPE
			key.pressed = true
			Input.parse_input_event(key)
			_flush()
			await process_frame
			var up: InputEventKey = key.duplicate()
			up.pressed = false
			Input.parse_input_event(up)
			_flush()
			await _frames(3)
		"ctrlz":
			await _ctrl_z()
			undone = true
		"button_undo":
			await _press_button("undo")
			undone = true
		"full":
			_main.call("use_controls", &"full")
			await _frames(6)
			_main.call("use_controls", &"simple")
			await _frames(6)
		"resize":
			root.size_changed.emit()
			await _frames(4)
		"language":
			Language.apply("de")
			await _frames(4)
	var mid_drawn: int = _world.drawn_ids().size()
	var mid_hold: int = int(_simple.get("_hold")) if _branch else 0
	# Let go where the finger is now.
	if how != "full":
		await _up(end)
	if how == "second" and not _headless():
		_touch(1, end + Vector2(80, 0), false)
		await _frames(2)
	await _frames(4)
	var settled: int = await _seat_done()
	if how == "language":
		Language.apply("en")
		await _frames(4)
	if _sheet().is_open():
		_sheet().close()
		await _frames(2)
	var now_sig: Array = _sig()
	var lost: Array = []
	var extra: Array = []
	for one: String in sig:
		if not now_sig.has(one):
			lost.append(one)
	for one: String in now_sig:
		if not sig.has(one):
			extra.append(one)
	# What a let-go may rightly change: an undo takes the paint back (the
	# 1 x 4's colour); a drag let go lays the stack elsewhere, the three moved
	# together onto studs; nothing else.
	var fine: bool = true
	var said: String = ""
	if undone:
		lost = lost.filter(func(s: Variant) -> bool: return not str(s).begins_with("3010 25 "))
		extra = extra.filter(func(s: Variant) -> bool: return not str(s).begins_with("3010 2 "))
	if not lost.is_empty() or not extra.is_empty():
		# Moved as a whole stack only.
		var moved_ok: bool = lost.size() == 3 and extra.size() == 3 and when == "dragged"
		fine = moved_ok
		said = "lost %s, made %s" % [str(lost), str(extra)]
	var counts_n: int = _sig().size()
	_check("%s while %s: %d parts as before (%d), %s; nothing drawn lifted (%d drawn %d ms after; %d while held, %d at the %s), no hold left (%d), undo depth %d (was %d)"
		% [how, when, counts_n, sig.size(), said if not said.is_empty() else "every part where it stood",
		_world.drawn_ids().size(), settled, hold_drawn, mid_drawn, how, int(_simple.get("_hold")) if _branch else 0,
		_depth(), depth], fine and counts_n == sig.size() and _world.drawn_ids().is_empty()
		and (not _branch or int(_simple.get("_hold")) == 0))
	if not lost.is_empty() and fine:
		_note2("laid elsewhere as a whole: %s" % str(extra))
	_builder.clear_selection()
	_say_nothing()


# -- autosave mid-lift ------------------------------------------------------------------


func _case_autosave() -> void:
	var ids: Array = await _stack()
	if ids.is_empty() or ids.has(0):
		_check("the stack laid", false)
		return
	_store.keeps = true
	_store.touch()
	_store.write_now()
	await _frames(2)
	var text: String = _text()
	var lines_before: Array = _part_lines(FileAccess.get_file_as_string(ModelStore.autosave()))
	var at: Vector2 = await _hold(int(ids[0]))
	_store.touch()
	var held_lines: Array = _part_lines(FileAccess.get_file_as_string(_store.write_now()))
	_check("written while the stack is held: each part once, where it stands (%d lines, %d before)" % [
		held_lines.size(), lines_before.size()], held_lines == lines_before and not lines_before.is_empty())
	var end: Vector2 = await _drag_part(at, _lift_to(), 8)
	_store.touch()
	var mid_lines: Array = _part_lines(FileAccess.get_file_as_string(_store.write_now()))
	var same: bool = mid_lines == lines_before
	_check("written mid-lift: each part once, where it stood (%d lines, %d before)%s" % [mid_lines.size(),
		lines_before.size(), "" if same else ": " + str(_set_diff(lines_before, mid_lines))], same)
	end = await _drag_part(end, _lift_to(), 8, 8)
	await _up(end)
	await _seat_done()
	_store.touch()
	var after_lines: Array = _part_lines(FileAccess.get_file_as_string(_store.write_now()))
	_check("written after the lift: %d lines, every part once (the stack's three moved)" % after_lines.size(),
		after_lines.size() == lines_before.size() and _set_diff(lines_before, after_lines).size() == 6)
	_store.keeps = false
	_check("...and the model's text then is not the text before (it moved)", _text() != text)


func _part_lines(text: String) -> Array:
	var out: Array = []
	for line: String in text.replace("\r", "").split("\n"):
		if line.strip_edges().begins_with("1 "):
			out.append(line.strip_edges())
	out.sort()
	return out


func _set_diff(a: Array, b: Array) -> Array:
	var out: Array = []
	for x: Variant in a:
		if not b.has(x):
			out.append("-" + str(x))
	for x: Variant in b:
		if not a.has(x):
			out.append("+" + str(x))
	return out


# -- bridge ----------------------------------------------------------------------------


func _case_bridge() -> void:
	if not await _base("3001"):
		return
	var p1: int = _lay("3003", 71, -40.0, 0.0)
	var p2: int = _lay("3003", 71, 40.0, 0.0)
	var bridge: int = _lay("3001", 4, 0.0, 1.0)
	var top: int = _lay("3004", 14, 0.0, 2.0, -10.0)
	await _laid()
	if not _check("laid: a 2 x 4 across two 2 x 2 posts, a 1 x 2 on its middle (%d %d %d %d)" % [p1, p2, bridge, top],
			p1 != 0 and p2 != 0 and bridge != 0 and top != 0):
		return
	var text: String = _text()
	var depth: int = _depth()
	var sig: Array = _sig()
	var was_p1: Transform3D = _world.get_brick(p1).transform
	await _hold_drag(p1, _lift_to())
	var now: Array = _sig()
	var changed: Array = _set_diff(sig, now)
	_check("a post held and lifted: it alone moved (%s), the bridge, its 1 x 2 and the other post as they were" % str(
		changed), changed.size() == 2 and not _world.get_brick(p1).transform.is_equal_approx(was_p1))
	if _branch:
		_note2("the hold lifted %s" % str(_simple.get("_hold_stack")))
	await _undo_back(text, depth, "the post's lift")
	var was_b: Transform3D = _world.get_brick(bridge).transform
	await _hold_drag(bridge, _lift_to())
	now = _sig()
	changed = _set_diff(sig, now)
	_check("the bridge held and lifted: it and its 1 x 2 moved together (%s), the posts as they were" % str(changed),
		changed.size() == 4 and not _world.get_brick(bridge).transform.is_equal_approx(was_b)
		and _world.get_brick(p1).transform.is_equal_approx(was_p1))
	await _undo_back(text, depth, "the bridge's lift")


# -- hinge -----------------------------------------------------------------------------


func _case_hinge() -> void:
	if not await _base("3001"):
		return
	var base: int = _lay("3001", 72, 0.0, 0.0)
	# The top at the base's own place, as LDraw files lay them (grab_probe).
	var hinge: int = _lay("3937", 4, 0.0, 1.0, -10.0)
	var top: int = _lay("3938", 1, 0.0, 1.0, -10.0)
	await _laid()
	_note2("hinge laid: base %d, 3937 %d, 3938 %d; the 3938 held by %s; Simple leaves: \"%s\" \"%s\"" % [base, hinge, top,
		str(_held_by(top)) if top != 0 else "-", str(_simple.call("left_alone", hinge)) if hinge != 0 else "-",
		str(_simple.call("left_alone", top)) if top != 0 else "-"])
	if not _check("laid: a hinge on a 2 x 4", base != 0 and hinge != 0):
		return
	var text: String = _text()
	var depth: int = _depth()
	var sig: Array = _sig()
	var at: Vector2 = await _hold(base)
	if _branch:
		_note2("held: the stack %s, the line \"%s\"" % [str(_simple.call("hold_stack")), str(_simple.call("hint"))])
	var end: Vector2 = await _drag_part(at, _lift_to(), 16)
	await _up(end)
	await _seat_done()
	var changed: Array = _set_diff(sig, _sig())
	var moved: int = changed.size() / 2
	var whole: bool = moved == (3 if top != 0 else 2) or moved == 0
	_check("the 2 x 4 under the hinge held and lifted: all of it moved together or none (%d of %d moved: %s; said \"%s\")"
		% [moved, 3 if top != 0 else 2, str(changed), _said()], whole)
	if top != 0 and moved > 0:
		_check("...the hinge's top still on its base (held by %s)" % str(_held_by(top)), _held_by(top).has(hinge))
	if moved > 0:
		await _undo_back(text, depth, "the lift")


# -- family: every member swapped in, over parts on, under and beside it -----------------


## Fixed lists for pre261 (no family there): Full's Replace with each.
const FAMILY_B := {
	"3010": ["3005", "3004", "3622", "3009", "3008", "6111", "6112", "2465"],
	"3710": ["3024", "3023", "3623", "3666", "3460", "4477", "60479"],
	"3039": ["3040", "3038", "3037", "3298", "4286", "3044"],
}


func _case_family() -> void:
	for spec: Array in [["3010", "a 1 x 4 brick", 1.0], ["3710", "a 1 x 4 plate", 8.0 / 24.0],
			["3039", "a 2 x 2 slope", 1.0]]:
		await _family_round(str(spec[0]), str(spec[1]), float(spec[2]))


func _family_round(part: String, words: String, height: float) -> void:
	if not await _base("3001"):
		return
	var under: int = _lay("3001", 71, 0.0, 0.0)
	var target: int = 0
	var on: int = 0
	var beside: int = 0
	if part == "3039":
		target = _lay(part, 4, -20.0, 1.0, 0.0)
		beside = _lay("3003", 2, 20.0, 1.0, 0.0)
	else:
		target = _lay(part, 4, 0.0, 1.0, -10.0)
		on = _lay("3004", 14, -20.0, 1.0 + height, -10.0)
		beside = _lay(part, 2, 0.0, 1.0, 10.0)
	if target == 0:
		_check("%s laid" % words, false)
		return
	_world.get_brick(target).step = 1
	await _laid()
	var members: Array = []
	if _branch:
		# The order (and its families) is made once a sheet first opens.
		var at: Vector2 = await _hold(target)
		if at.x != INF:
			await _up(at)
			await _await_order()
			if _sheet().is_open():
				_sheet().close()
				await _frames(2)
		members = (_sheet().call("family_of", part) as Array).slice(0, 14)
		_builder.clear_selection()
		await _frames(2)
	else:
		members = FAMILY_B.get(part, [])
	_note2("%s (%d), on it %d, under it %d, beside it %d; its family: %s" % [words, target, on, under, beside,
		str(members)])
	var swapped: int = 0
	var refused: Array = []
	for member: Variant in members:
		var text: String = _text()
		var depth: int = _depth()
		var sig: Array = _sig()
		var t: int = _brick_of_colour(4)
		var was: BrickWorld.Brick = _world.get_brick(t)
		var was_line: String = _sig_of(t)
		var why: String = await _swap(t, str(member))
		if not why.is_empty():
			refused.append("%s: %s" % [member, why])
			_check("%s -> %s refused (%s): nothing changed (text, undo depth, parts)" % [part, member, why],
				_text() == text and _depth() == depth and _sig() == sig)
			continue
		swapped += 1
		var now: int = _brick_of_colour(4)
		var brick: BrickWorld.Brick = _world.get_brick(now)
		var rest_was: Array = sig.duplicate()
		rest_was.erase(was_line)
		var rest_now: Array = _sig()
		rest_now.erase(_sig_of(now))
		var held: bool = on == 0 or not _held_by(on).is_empty()
		_check("%s -> %s swapped: part %s, colour %d, step %d (was 1), group [%s] kept; nothing else moved; %s; the new part held by %s"
			% [part, member, brick.part_id if brick else "?", brick.color_code if brick else -1,
			brick.step if brick else -9, brick.group if brick else "?",
			"the 1 x 2 on it still held" if held else "the 1 x 2 on it LEFT IN THE AIR",
			str(_held_by(now)) if now else "-"],
			brick != null and brick.part_id.begins_with(str(member)) and brick.color_code == 4 and brick.step == 1
			and brick.group == was.group and rest_now == rest_was and held and not _held_by(now).is_empty())
		await _undo_back(text, depth, "%s's swap" % member)
	_note2("%s: %d swapped, %d refused: %s" % [words, swapped, refused.size(), str(refused)])


## Why a 1 x 4 plate's swaps were refused: the plate alone, with a 1 x 2 on
## it, with a plate beside it, each for a 1 x 6 and a 1 x 2 plate.
func _case_plates() -> void:
	for how: String in ["alone", "a brick on it", "a plate beside it", "on the plate"]:
		for member: String in ["3666", "3023"]:
			if not await _base("3001"):
				return
			var t: int = 0
			if how == "on the plate":
				t = _lay("3710", 4, 0.0, 0.0, -10.0)
			else:
				_lay("3001", 71, 0.0, 0.0)
				t = _lay("3710", 4, 0.0, 1.0, -10.0)
			if how == "a brick on it":
				_lay("3004", 14, -20.0, 1.0 + 8.0 / 24.0, -10.0)
			elif how == "a plate beside it":
				_lay("3710", 2, 0.0, 1.0, 10.0)
			await _laid()
			var text: String = _text()
			var depth: int = _depth()
			var why: String = await _swap(t, member)
			_note2("1 x 4 plate %s -> %s: %s" % [how, member, "swapped" if why.is_empty() else why])
			if why.is_empty():
				await _undo_back(text, depth, "the swap")


func _brick_of_colour(colour: int) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.color_code == colour and not _store.scenery.has(brick.id):
			return brick.id
	return 0


func _sig_of(id: int) -> String:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	if brick == null:
		return ""
	var t: Transform3D = brick.transform
	return "%s %d %s %s %s %s %d [%s] [%s]" % [brick.part_id, brick.color_code,
		str(t.origin.snapped(Vector3.ONE * 0.01)), str(t.basis.x.snapped(Vector3.ONE * 0.001)),
		str(t.basis.y.snapped(Vector3.ONE * 0.001)), str(t.basis.z.snapped(Vector3.ONE * 0.001)),
		brick.step, brick.group, brick.unit]


# -- assembly: a part in a sub-assembly, a part turned off the quarters ------------------


func _case_assembly() -> void:
	for how: String in ["sub-assembly", "turned 45"]:
		if not await _base("3001"):
			return
		_lay("3001", 71, 0.0, 0.0)
		var t: int = 0
		if how == "sub-assembly":
			t = _lay("3010", 4, 0.0, 1.0, -10.0)
			_lay("3004", 14, -20.0, 2.0, -10.0)
			_builder.clear_selection()
			_builder.select_brick(t, false)
			_builder.name_group("Wing")
		else:
			t = _builder.put_part("3010", 4, Transform3D(Basis(Vector3.UP, PI * 0.25) * _t0.basis,
				_t0.origin + Vector3.UP * 24.0))
		await _laid()
		if t == 0:
			_check("%s: laid" % how, false)
			continue
		var text: String = _text()
		var depth: int = _depth()
		var sig: Array = _sig()
		var group: String = _world.get_brick(t).group
		var basis: Basis = _world.get_brick(t).transform.basis
		var why: String = await _swap(t, "3009")
		var now: int = _brick_of_colour(4)
		var brick: BrickWorld.Brick = _world.get_brick(now)
		_note2("%s (Simple leaves it: \"%s\"): a swap for a 1 x 6: %s; said \"%s\"" % [how,
			str(_simple.call("left_alone", now)) if _branch else "-", "swapped" if why.is_empty() else why, _said()])
		if why.is_empty():
			_check("%s: swapped, its group [%s] and turn kept (group now [%s])" % [how, group, brick.group],
				brick.group == group and brick.transform.basis.is_equal_approx(basis))
			await _undo_back(text, depth, "the swap")
		else:
			_check("%s: refused, nothing changed" % how, _text() == text and _depth() == depth and _sig() == sig)
		if _sheet().is_open():
			_sheet().close()
			await _frames(2)


# -- minifig ---------------------------------------------------------------------------


const FIG := """0 A minifig on a brick
0 Name: smrev_fig.ldr
1 4 0 44 10 1 0 0 0 1 0 0 0 1 3001.dat
1 0 0 0 10 1 0 0 0 1 0 0 0 1 3815b.dat
1 0 0 12 10 1 0 0 0 1 0 0 0 1 3816c.dat
1 0 0 12 10 1 0 0 0 1 0 0 0 1 3817c.dat
1 15 0 -32 10 1 0 0 0 1 0 0 0 1 973.dat
1 14 0 -56 10 1 0 0 0 1 0 0 0 1 3626b.dat
"""


func _case_minifig() -> void:
	await _fresh()
	var path: String = ProjectSettings.globalize_path("user://smrev_fig.ldr")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FIG)
	file.close()
	if not _check("a minifig on a brick opened", await _open(path)):
		return
	await _frames(10)
	for part: String in ["973", "3626b", "3815b"]:
		var id: int = _id_of(part)
		if id == 0:
			_note2("%s not found" % part)
			continue
		var text: String = _text()
		var depth: int = _depth()
		var sig: Array = _sig()
		var to: String = "3626c" if part == "3626b" else ("973" if part != "973" else "76382")
		if _branch:
			var at: Vector2 = await _hold(id)
			if at.x == INF:
				_note2("%s: no point to hold" % part)
				continue
			var stack: Array = _simple.call("hold_stack")
			await _up(at)
			var open: bool = _sheet().is_open()
			var listed: Array = (_sheet().get("listed") as Array).slice(0, 6) if open else []
			_note2("%s held: the stack %s; let go: More like this %s %s; said \"%s\"" % [part, str(stack),
				"open, listing" if open else "not open", str(listed), _said()])
			if open and listed.size() > 1:
				to = str(listed[1])
			if _sheet().is_open():
				_sheet().close()
				await _frames(2)
		var why: String = await _swap(id, to)
		var changed: Array = _set_diff(sig, _sig())
		_note2("%s -> %s: %s (%d lines changed)" % [part, to, "swapped" if why.is_empty() else why, changed.size()])
		if why.is_empty():
			_check("%s -> %s: only that part changed (%s)" % [part, to, str(changed)], changed.size() == 2)
			await _undo_back(text, depth, "the swap")
		else:
			_check("%s refused: nothing changed" % part, _text() == text and _depth() == depth)
		if _sheet().is_open():
			_sheet().close()
			await _frames(2)


func _id_of(part: String) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part:
			return brick.id
	return 0


# -- edge: a held stack dragged off the screen and let go there ---------------------------


func _case_edge() -> void:
	var ids: Array = await _stack()
	if ids.is_empty() or ids.has(0):
		_check("the stack laid", false)
		return
	var text: String = _text()
	var sig: Array = _sig()
	var depth: int = _depth()
	var at: Vector2 = await _hold(int(ids[0]))
	var end: Vector2 = await _drag_part(at, Vector2(-40.0, at.y), 16)
	await _frames(2)
	await _up(end)
	await _seat_done()
	var changed: Array = _set_diff(sig, _sig())
	var all_held: bool = true
	for id: int in ids:
		if _world.get_brick(id) == null or _held_by(id).is_empty():
			all_held = false
	_check("a held stack dragged off the screen's edge and let go there: %d parts (was %d), %d lines changed, every part of it held (%s); undo depth %d (was %d)"
		% [_sig().size(), sig.size(), changed.size(), str(all_held), _depth(), depth],
		_sig().size() == sig.size() and (changed.is_empty() or changed.size() == 6) and all_held
		and _world.drawn_ids().is_empty())
	if not changed.is_empty():
		await _undo_back(text, depth, "the lift off the edge")


# -- sideplain: a plain drag of a part with a plate on its side above it ----------------


func _case_sideplain() -> void:
	for how: String in ["hold", "plain"]:
		await _fresh()
		var assistant: Node = _main.get("_assistant")
		var ids: Array = []
		for raw: Dictionary in [{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
				{"part": "87087", "color": 1, "x": 0, "y": 3, "z": 0, "rot": 0},
				{"part": "3024", "color": 15, "x": 0, "y": 3.5, "z": 1, "face": "+z", "rot": 0}]:
			var mesh: Lbm.PartMesh = _library.mesh_for(str(raw["part"]))
			var at: Transform3D = assistant.call("_transform", Assistant.Placement.from_dict(raw), mesh)
			ids.append(_builder.put_part(str(raw["part"]), int(raw["color"]), at))
		await _laid()
		if ids.has(0):
			_check("%s: laid" % how, false)
			continue
		var text: String = _text()
		var depth: int = _depth()
		var at: Vector2 = _point_on_part(int(ids[0]))
		if at.x == INF:
			_note2("%s: no point on the 2 x 4" % how)
			continue
		await _down(at)
		if how == "hold":
			var from: int = Time.get_ticks_msec()
			while Time.get_ticks_msec() - from < HOLD_WAIT_MS:
				await process_frame
		var end: Vector2 = await _drag_part(at, _lift_to(), 16)
		await _up(end)
		await _seat_done()
		var moved: Array = []
		for id: int in ids:
			if _world.get_brick(id) != null and _text() != text:
				moved.append(id)
		var air: bool = _held_by(int(ids[2])).is_empty()
		_check("%s drag of the 2 x 4 under the 87087 with a plate on its side: the plate %s (moved: %s, said \"%s\")"
			% [how, "LEFT IN THE AIR" if air else "held", "yes" if _text() != text else "nothing", _said()], not air)
		if _text() != text:
			await _undo_back(text, depth, "the drag")


# -- time (a window) ------------------------------------------------------------------


## Frames timed from now until [param done] says so or [param most_ms] pass:
## [frames, over 16.7 ms, the longest ms, the most main-thread CPU ms one
## frame took (the box's load moves it far less than the wall clock)].
func _time_until(done: Callable, most_ms: int) -> Array:
	var from: int = Time.get_ticks_msec()
	var was: int = Time.get_ticks_usec()
	var cpu_was: int = _cpu_us()
	var frames: int = 0
	var over: int = 0
	var longest: float = 0.0
	var cpu_most: float = 0.0
	while Time.get_ticks_msec() - from < most_ms:
		await process_frame
		var now: int = Time.get_ticks_usec()
		var cpu: int = _cpu_us()
		var ms: float = (now - was) / 1000.0
		cpu_most = maxf(cpu_most, (cpu - cpu_was) / 1000.0)
		was = now
		cpu_was = cpu
		frames += 1
		if ms > 16.7:
			over += 1
		longest = maxf(longest, ms)
		if done.is_valid() and bool(done.call()):
			break
	return [frames, over, snappedf(longest, 0.1), snappedf(cpu_most, 0.1)]


func _case_time() -> void:
	if _headless():
		_note2("time: a window's (frames headless are FramePace's slices)")
		return
	# A 40-high stack of 2 x 4s, held by its bottom and lifted.
	for round: int in 3:
		if not await _base("3001"):
			return
		var ids: Array = []
		for n: int in 40:
			ids.append(_lay("3001", [4, 1, 14, 2][n % 4], 0.0, float(n)))
		await _laid()
		await _press_fit()
		await _frames(20)
		var bottom: int = int(ids[0])
		var at: Vector2 = _point_on_part(bottom)
		if at.x == INF:
			_note2("round %d: no point on the stack's bottom" % round)
			continue
		await _down(at)
		var hold: Array = await _time_until(Callable(), 900)
		var to: Vector2 = _base_point(-0.4, 0.4)
		var was: Vector2 = at
		var from_us: int = Time.get_ticks_usec()
		var over: int = 0
		var longest: float = 0.0
		var last: int = from_us
		for n: int in 24:
			var now: Vector2 = at.lerp(to, smoothstep(0.0, 1.0, float(n + 1) / 24.0))
			_move(now, was)
			was = now
			await process_frame
			var t: int = Time.get_ticks_usec()
			var ms: float = (t - last) / 1000.0
			last = t
			if ms > 16.7:
				over += 1
			longest = maxf(longest, ms)
		await _up(was)
		var seat: Array = await _time_until(func() -> bool: return _world.drawn_ids().is_empty(), 1500)
		var moved: int = 0
		for id: int in ids:
			if _world.get_brick(id) != null and not _world.get_brick(id).transform.is_equal_approx(
					Transform3D(_t0.basis, _t0.origin + Vector3.UP * 24.0 * ids.find(id))):
				moved += 1
		print("  TIME stack40 round %d load %s: hold %d frames, %d over 16.7 ms, longest %.1f (CPU %.1f); drag 24 frames, %d over, longest %.1f; let go %d frames, %d over, longest %.1f (CPU %.1f); %d of 40 moved"
			% [round, _load(), hold[0], hold[1], hold[2], hold[3], over, snappedf(longest, 0.1), seat[0], seat[1],
			seat[2], seat[3], moved])
	# Orthanc: a hold on three of its parts, let go there.
	if not await _open_big(ORTHANC):
		_note2("Orthanc did not open")
		return
	_main.call("use_controls", &"simple")
	await _frames(60)
	await _settle()
	var picked: Array = _orthanc_parts(3)
	for n: int in picked.size():
		var id: int = int(picked[n])
		var at: Vector2 = _point_on_part(id)
		if at.x == INF:
			continue
		var riders: Dictionary = Carry.riders(_world, _builder.lattice, [id], _store.scenery, _builder.takes,
			_builder.locked)
		await _down(at)
		var hold: Array = await _time_until(Callable(), 1200)
		await _up(at)
		var after: Array = await _time_until(Callable(), 1500)
		print("  TIME orthanc part %d (%d riders, Simple: \"%s\") load %s: held 1.2 s %d frames, %d over 16.7 ms, longest %.1f (CPU %.1f); let go 1.5 s %d frames, %d over, longest %.1f (CPU %.1f); sheet open %s"
			% [id, (riders["riders"] as Array).size(), str(_simple.call("left_alone", id)), _load(), hold[0], hold[1],
			hold[2], hold[3], after[0], after[1], after[2], after[3], str(_sheet().is_open())])
		if _sheet().is_open():
			_sheet().close()
		_builder.clear_selection()
		await _frames(30)


## The most main-thread CPU ms any of the next [param count] frames took.
func _frames_cpu(count: int) -> float:
	var most: float = 0.0
	var was: int = _cpu_us()
	for n: int in count:
		await process_frame
		var now: int = _cpu_us()
		most = maxf(most, (now - was) / 1000.0)
		was = now
	return snappedf(most, 0.1)


## Where the hold's long frame goes (a window): on a 40-high stack, each
## piece of Simple's hold timed alone, its call and the next frame's
## main-thread CPU: what lifts (Carry.riders), Simple's rule on each part
## (left_alone), the stack chosen (40 select_brick), the stack drawn up
## (set_drawn); then the branch's whole _take_hold.
func _case_holdcost() -> void:
	if _headless():
		return
	for round: int in 3:
		if not await _base("3001"):
			return
		var ids: Array = []
		for n: int in 40:
			ids.append(_lay("3001", [4, 1, 14, 2][n % 4], 0.0, float(n)))
		await _laid()
		await _press_fit()
		await _frames(30)
		var bottom: int = int(ids[0])
		var parts: Array = []
		var us: int = Time.get_ticks_usec()
		var found: Dictionary = Carry.riders(_world, _builder.lattice, [bottom], _store.scenery, _builder.takes,
			_builder.locked)
		parts.append("riders %.1f ms (%d)" % [(Time.get_ticks_usec() - us) / 1000.0, (found["riders"] as Array).size()])
		us = Time.get_ticks_usec()
		for id: Variant in found["riders"]:
			_simple.call("left_alone", int(id))
		parts.append("left_alone x%d %.1f ms" % [(found["riders"] as Array).size(), (Time.get_ticks_usec() - us) / 1000.0])
		us = Time.get_ticks_usec()
		_builder.clear_selection()
		for id: int in ids:
			_builder.select_brick(id, true)
		var call_ms: float = (Time.get_ticks_usec() - us) / 1000.0
		var next: Array = [0, 0, 0, await _frames_cpu(3)]
		parts.append("select 40 %.1f ms, next frame CPU %.1f" % [call_ms, next[3]])
		await _frames(10)
		var drawn: Dictionary = {}
		for id: int in ids:
			var at: Transform3D = _world.get_brick(id).transform
			drawn[id] = Transform3D(at.basis, at.origin + Vector3.UP * 6.0)
		us = Time.get_ticks_usec()
		_world.set_drawn(drawn)
		call_ms = (Time.get_ticks_usec() - us) / 1000.0
		next = [0, 0, 0, await _frames_cpu(3)]
		parts.append("set_drawn 40 %.1f ms, next frame CPU %.1f" % [call_ms, next[3]])
		_world.set_drawn({})
		_builder.clear_selection()
		await _frames(20)
		if _branch:
			_simple.set("_brick", bottom)
			us = Time.get_ticks_usec()
			_simple.call("_take_hold")
			call_ms = (Time.get_ticks_usec() - us) / 1000.0
			next = [0, 0, 0, await _frames_cpu(3)]
			parts.append("_take_hold %.1f ms, next frame CPU %.1f" % [call_ms, next[3]])
			_simple.call("_let_go_of_hold", true)
			await _frames(20)
		print("  HOLDCOST round %d load %s: %s" % [round, _load(), "; ".join(parts)])


## [param count] of Orthanc's parts Simple may act on, low ones with much on
## them first, each with a point on the screen.
func _orthanc_parts(count: int) -> Array:
	# The parts seen at a grid of points over the model's room, those with
	# the most standing on them first.
	var room: Rect2 = (_simple.call("model_room", root.get_visible_rect()) as Rect2).grow(-Phone.px(root, 20.0))
	var riders: Dictionary = {}
	for i: int in 12:
		for j: int in 16:
			var at: Vector2 = room.position + room.size * Vector2((i + 0.5) / 12.0, (j + 0.5) / 16.0)
			var id: int = _verbs.brick_at(at)
			if id == 0 or riders.has(id) or _store.scenery.has(id):
				continue
			riders[id] = (Carry.riders(_world, _builder.lattice, [id], _store.scenery, _builder.takes,
				_builder.locked)["riders"] as Array).size()
	var seen: Array = []
	for id: int in riders:
		seen.append([-int(riders[id]), id])
	seen.sort()
	_note2("Orthanc: %d parts seen (%d parts, room %s), the most riders %s" % [seen.size(), _world.brick_count(),
		str(room), str(seen.slice(0, count))])
	var out: Array = []
	for one: Array in seen.slice(0, count):
		out.append(int(one[1]))
	return out


# -- look (a window) --------------------------------------------------------------------


func _case_look() -> void:
	if _headless():
		return
	if not await _base("3001"):
		return
	var a: int = _lay("3001", 4, 0.0, 0.0)
	_lay("3001", 0, 0.0, 1.0)
	_lay("3003", 1, 0.0, 2.0)
	_lay("3010", 70, 0.0, 0.0, 70.0)
	await _laid()
	await _shot("tray")
	if _branch:
		var at: Vector2 = await _hold(a)
		await _shot("held")
		await _up(at)
		await _await_order()
		await _frames(10)
		await _shot("like_sheet")
		_sheet().close()
		await _frames(4)
	_simple.call("open_more", SimpleMore.COLOUR_SHEET)
	await _frames(20)
	await _shot("colours")
	_sheet().close()
	await _frames(4)
