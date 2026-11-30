## simplemore3: smrev's three findings in Simple's round 2, each at its cause.
## Built on smrev's own probe (its scenes, fingers and what-holds-a-part).
##
##   godot --headless --path . --script src/dev/simplemore3_probe.gd -- --headless-ok
##   tools/probe.sh simplemore3_probe -- --headless-ok
##   tools/probe.sh simplemore3_probe -- --headless-ok --case=plates,full
##
## --case= (all when not said):
##   plates   F2. A 1 x 4 plate laid at a plate's height (smrev laid its
##            plates a brick high: 16 LDU over what was under them) on a
##            2 x 4, on the baseplate, beside a plate, under a 1 x 2, and one
##            put down by the tray onto a 2 x 4: each held before; swapped for
##            a 1 x 6 and a 1 x 2 plate, still held, one Undo back. And
##            smrev's own plate, a brick high: held by nothing before, so
##            "would stand on nothing" is true of it.
##   family   F2. Every family member of a 1 x 4 plate laid at a plate's
##            height, as smrev's family case does it for bricks: most swap.
##   full     F1 in Full. Full's Replace (the same test as Simple's swap,
##            Builder.left_in_the_air): a 1 x 1 hanging under a 1 x 4 and a
##            sticker on a 1 x 4's side, each swapped for a 1 x 2: refused,
##            the part or sticker still held, the model's text unchanged, the
##            verb's line says why; for a 1 x 6, which still holds them,
##            swapped. A plate on an 87087's side stud, the 87087 swapped for
##            a plain 1 x 1: swapped, the plate's back against its side a
##            joint as Select by reads one (smrev's snot check reads it so).
##   chain    F1. A 1 x 1 under a 1 x 1 under the 1 x 4's end: the whole
##            hanging piece, two deep, flashed and refused.
##   select   F3. A hold on a 40-high stack: the selection says it changed
##            once, the 40 chosen; its call's CPU.
##   sticker  A sticker lying on top of a 1 x 4 is lifted with it by the
##            hold; one on its side refuses the lift (smrev N1).
## Exits non-zero when a check fails.
extends "res://src/dev/smrev_probe.gd"


func _probe_name() -> String:
	return "simplemore3_probe"


func _run() -> void:
	if not await _start("plates,family,full,chain,select,sticker"):
		return
	_branch = _simple.has_method("more_swap")
	if not _check("this tree has Simple's hold and swap (simplemore2 and on)", _branch):
		_end()
		return
	for one: String in ["plates", "family", "full", "chain", "select", "sticker"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"plates":
				await _case_plates3()
			"family":
				await _case_family3()
			"full":
				await _case_full()
			"chain":
				await _case_chain()
			"select":
				await _case_select()
			"sticker":
				await _case_sticker3()
	_end()


func _end() -> void:
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


## A plate's height in bricks: 8 LDU of 24. A part's origin is its top, so a
## plate on a brick's top is laid a plate (not a brick) over that brick.
const PLATE := 8.0 / 24.0


# -- F2: plates laid as plates lie ---------------------------------------------------


func _case_plates3() -> void:
	for how: String in ["on a 2 x 4", "a 1 x 2 on it", "a plate beside it", "on the baseplate", "put by the tray"]:
		for member: String in ["3666", "3023b"]:
			if not await _base("3001"):
				return
			var t: int = 0
			var on: int = 0
			if how == "on the baseplate":
				t = _lay("3710", 4, 0.0, PLATE - 1.0, -10.0)
			elif how == "put by the tray":
				var under: int = _lay("3001", 71, 0.0, 0.0)
				await _laid()
				t = await _tray_onto(under, "3710")
			else:
				_lay("3001", 71, 0.0, 0.0)
				t = _lay("3710", 4, 0.0, PLATE, -10.0)
				if how == "a 1 x 2 on it":
					on = _lay("3004", 14, -20.0, PLATE + 1.0, -10.0)
				elif how == "a plate beside it":
					_lay("3710", 2, 0.0, PLATE, 10.0)
			await _laid()
			if not _check("1 x 4 plate %s: laid, held before the swap (by %s)" % [how, str(_held_by(t))],
					t != 0 and not _held_by(t).is_empty() and (on == 0 or not _held_by(on).is_empty())):
				continue
			var text: String = _text()
			var depth: int = _depth()
			var why: String = await _swap(t, member)
			var now: int = _brick_of_colour(4)
			var brick: BrickWorld.Brick = _world.get_brick(now)
			_check("1 x 4 plate %s -> %s: swapped (%s), the new plate held by %s%s" % [how, member,
				"swapped" if why.is_empty() else why, str(_held_by(now)),
				"" if on == 0 else ", the 1 x 2 on it held by %s" % str(_held_by(on))],
				why.is_empty() and brick != null and brick.part_id == member and not _held_by(now).is_empty()
				and (on == 0 or not _held_by(on).is_empty()))
			if why.is_empty():
				await _undo_back(text, depth, "the plate's swap")
	# smrev's own plate: laid a brick (24 LDU) over the 2 x 4, so 16 LDU over it.
	if not await _base("3001"):
		return
	_lay("3001", 71, 0.0, 0.0)
	var high: int = _lay("3710", 4, 0.0, 1.0, -10.0)
	await _laid()
	var box: AABB = _box_of(high)
	var why: String = await _swap(high, "3666")
	_check("smrev's plate, laid a brick high: its foot %.0f LDU over the 2 x 4's top, held by %s; refused \"%s\"" % [
		box.position.y - (_plate_top + 24.0), str(_held_by(high)), why],
		_held_by(high).is_empty() and why.contains("nothing"))


## [param part] put by the tray onto the top of [param under], as a finger
## does: the new part's id, 0 if none.
func _tray_onto(under: int, part: String) -> int:
	var box: AABB = _box_of(under)
	var c: Vector3 = box.get_center()
	var at: Vector2 = _camera.unproject_position(Vector3(c.x, box.end.y, c.z - 5.0))
	# Red, as the other scenes' plate is (_brick_of_colour finds it so).
	_simple.call("_on_swatch", 4)
	_simple.call("_take", part)
	_simple.call("_drop_from_tray", at, at)
	await _frames(3)
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	await _seat_done()
	var id: int = int(put[0]) if not put.is_empty() else 0
	_builder.forget_history()
	_builder.clear_selection()
	_note2("the tray put %s at %s on the 2 x 4 (%d)" % [part, str(_box_of(id).position) if id != 0 else "-", id])
	return id


func _case_family3() -> void:
	if not await _base("3001"):
		return
	_lay("3001", 71, 0.0, 0.0)
	var target: int = _lay("3710", 4, 0.0, PLATE, -10.0)
	var on: int = _lay("3004", 14, -20.0, PLATE + 1.0, -10.0)
	var beside: int = _lay("3710", 2, 0.0, PLATE, 10.0)
	_world.get_brick(target).step = 1
	await _laid()
	var at: Vector2 = await _hold(target)
	if at.x != INF:
		await _up(at)
		await _await_order()
		if _sheet().is_open():
			_sheet().close()
			await _frames(2)
	var members: Array = (_sheet().call("family_of", "3710") as Array).slice(0, 14)
	_builder.clear_selection()
	await _frames(2)
	_note2("a 1 x 4 plate (%d), on it %d, beside it %d; its family: %s" % [target, on, beside, str(members)])
	var swapped: int = 0
	var refused: Array = []
	for member: Variant in members:
		var text: String = _text()
		var depth: int = _depth()
		var sig: Array = _sig()
		var t: int = _brick_of_colour(4)
		var was: BrickWorld.Brick = _world.get_brick(t)
		var why: String = await _swap(t, str(member))
		if not why.is_empty():
			refused.append("%s: %s" % [member, why])
			_check("3710 -> %s refused (%s): nothing changed" % [member, why],
				_text() == text and _depth() == depth and _sig() == sig)
			continue
		swapped += 1
		var now: int = _brick_of_colour(4)
		var brick: BrickWorld.Brick = _world.get_brick(now)
		_check("3710 -> %s swapped: colour %d, step %d (was 1), group kept; the 1 x 2 on it held by %s; the new plate by %s"
			% [member, brick.color_code if brick else -1, brick.step if brick else -9, str(_held_by(on)),
			str(_held_by(now)) if now else "-"],
			brick != null and brick.color_code == 4 and brick.step == 1 and brick.group == was.group
			and not _held_by(on).is_empty() and not _held_by(now).is_empty())
		await _undo_back(text, depth, "%s's swap" % member)
	_note2("a 1 x 4 plate: %d swapped, %d refused: %s" % [swapped, refused.size(), str(refused)])
	_check("a 1 x 4 plate's family swaps (%d of %d; smrev saw 0 of 14 with its plate 16 LDU in the air)" % [swapped,
		members.size()], swapped * 2 >= members.size())


# -- F1 in Full: the same test ----------------------------------------------------------


## Full's own Replace of [param id] for [param part], as its verb does it (the
## part in hand, the selection, EditVerbs.replace): [swapped, the line said].
func _full_replace(id: int, part: String) -> Array:
	_builder.clear_selection()
	_builder.select_brick(id, false)
	_builder.held_part = part
	var said: Array = [""]
	var was: Callable = _verbs.say
	_verbs.say = func(line: String) -> void:
		said[0] = line
		was.call(line)
	var done: int = await _verbs.replace()
	_verbs.say = was
	await _frames(3)
	return [done, str(said[0])]


func _case_full() -> void:
	# A 1 x 1 under a 1 x 4's far end, the 1 x 4 on a post (smrev's under).
	if not await _base("3001"):
		return
	_lay("3003", 71, 0.0, 0.0)
	_lay("3003", 71, 0.0, 1.0)
	var a: int = _lay("3010", 4, 20.0, 2.0, -10.0)
	var c: int = _lay("3005", 14, 50.0, 1.0, -10.0)
	await _laid()
	var text: String = _text()
	var got: Array = await _full_replace(a, "3004")
	_check("Full's Replace of the 1 x 4 for a 1 x 2 over a hanging 1 x 1: refused (%d swapped), the 1 x 1 held by %s, the text as it was; said \"%s\"; flashed %s"
		% [int(got[0]), str(_held_by(c)), str(got[1]), str(_verbs.flashed)],
		int(got[0]) == 0 and not _held_by(c).is_empty() and _text() == text
		and str(got[1]).contains("held by nothing") and _verbs.flashed.has(a))
	got = await _full_replace(a, "3009")
	_check("...for a 1 x 6, which still covers the 1 x 1: swapped (%d), the 1 x 1 held by %s" % [int(got[0]),
		str(_held_by(c))], int(got[0]) == 1 and not _held_by(c).is_empty())
	# A plate on an 87087's side stud (smrev's snot).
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
	# A plate's back against a brick's plain side is joined as Select by reads
	# a joint (a side where either part's studs point), so a plain 1 x 1 still
	# holds it, as smrev's snot check reads it: Full swaps it, as Simple does.
	got = await _full_replace(int(ids[1]), "3005")
	_check("Full's Replace of the 87087 for a plain 1 x 1 by a plate on its side stud: swapped (%d), the plate joined to %s"
		% [int(got[0]), str(_held_by(int(ids[2])))], int(got[0]) == 1 and not _held_by(int(ids[2])).is_empty())
	# A sticker on a 1 x 4's side (smrev's sticker).
	if not await _base("3001"):
		return
	var beam: int = _lay("3010", 4, 0.0, 0.0)
	var stickers: GDScript = Later.script(&"Stickers")
	var box: AABB = _box_of(beam)
	var face: RefCounted = stickers.face_at(_world, _library, box.get_center() + _side() * 60.0, -_side(), false,
		Vector3.UP)
	var s: int = stickers.stick(_builder, STICKER, face, 15) if face != null else 0
	await _laid()
	text = _text()
	got = await _full_replace(beam, "3004")
	_check("Full's Replace of the 1 x 4 under a sticker on its side for a 1 x 2: refused (%d; \"%s\"), the sticker %.0f%% on a part"
		% [int(got[0]), str(got[1]), _sticker_on(s) * 100.0], s != 0 and int(got[0]) == 0 and _sticker_on(s) > 0.9
		and _text() == text and str(got[1]).contains("held by nothing"))
	# smrev's 1 x 4 lies half a stud off the 2 x 4's rows; a part swapped in
	# goes on the rows (Builder._in_place_of), 10 LDU from that face, and a
	# 1 x 6 there leaves the sticker over nothing, rightly. Laid on a row, a
	# 1 x 6 lies under all of it.
	if not await _base("3001"):
		return
	beam = _lay("3010", 4, 0.0, 0.0, -10.0)
	box = _box_of(beam)
	face = stickers.face_at(_world, _library, box.get_center() + _side() * 60.0, -_side(), false, Vector3.UP)
	s = stickers.stick(_builder, STICKER, face, 15) if face != null else 0
	await _laid()
	var was: Vector3 = _world.get_brick(beam).transform.origin
	got = await _full_replace(beam, "3009")
	var made: int = int(_builder.selection.keys()[0]) if _builder.selection.size() == 1 else 0
	_check("...a 1 x 4 on the 2 x 4's row, for a 1 x 6, under all of the sticker: swapped (%d; \"%s\"), laid %s from it, the sticker %.0f%% on a part"
		% [int(got[0]), str(got[1]), str(_world.get_brick(made).transform.origin - was) if made != 0 else "-",
		_sticker_on(s) * 100.0], s != 0 and int(got[0]) == 1 and _sticker_on(s) > 0.9)


# -- F1: a piece two deep -------------------------------------------------------------


func _case_chain() -> void:
	if not await _base("3001"):
		return
	_lay("3003", 71, 0.0, 0.0)
	_lay("3003", 71, 0.0, 1.0)
	_lay("3003", 71, 0.0, 2.0)
	var a: int = _lay("3010", 4, 20.0, 3.0, -10.0)
	var c1: int = _lay("3005", 14, 50.0, 2.0, -10.0)
	var c2: int = _lay("3005", 1, 50.0, 1.0, -10.0)
	await _laid()
	if not _check("laid: two 1 x 1s hanging one under the other from a 1 x 4's end (held by %s, %s)" % [
			str(_held_by(c1)), str(_held_by(c2))], _held_by(c1).has(a) and _held_by(c2).has(c1)):
		return
	var text: String = _text()
	var why: String = await _swap(a, "3004")
	_check("Simple's swap of the 1 x 4 for a 1 x 2: refused (%s), both 1 x 1s flashed (%s), the text as it was" % [why,
		str(_verbs.flashed)], why.contains("in the air") and _verbs.flashed.has(c1) and _verbs.flashed.has(c2)
		and _text() == text)


# -- F3: one change for the whole stack -------------------------------------------------


func _case_select() -> void:
	if not await _base("3001"):
		return
	var ids: Array = []
	for n: int in 40:
		ids.append(_lay("3001", [4, 1, 14, 2][n % 4], 0.0, float(n)))
	await _laid()
	await _frames(10)
	# The hold's pieces, each alone, main-thread CPU (headless: no drawing).
	for round: int in 3:
		var c0: int = _cpu_us()
		var found: Dictionary = Carry.riders(_world, _builder.lattice, [int(ids[0])], _store.scenery,
			_builder.takes, _builder.locked)
		var c1: int = _cpu_us()
		for rider: Variant in found["riders"]:
			_simple.call("left_alone", int(rider))
		var c2: int = _cpu_us()
		var films: Array = _builder.sticker_films()
		var c3: int = _cpu_us()
		_builder.films_on(ids, films)
		var c4: int = _cpu_us()
		_builder.select_bricks(ids)
		var c5: int = _cpu_us()
		_builder.clear_selection()
		var c6: int = _cpu_us()
		print("  HOLDCPU round %d: riders %.2f ms (%d), left_alone x%d %.2f, sticker_films %.2f, films_on %.2f, select_bricks %.2f, clear %.2f"
			% [round, (c1 - c0) / 1000.0, (found["riders"] as Array).size(), (found["riders"] as Array).size(),
			(c2 - c1) / 1000.0, (c3 - c2) / 1000.0, (c4 - c3) / 1000.0, (c5 - c4) / 1000.0, (c6 - c5) / 1000.0])
		await _frames(5)
	var told: Array = [0]
	var count: Callable = func(_n: int) -> void:
		told[0] += 1
	_builder.selection_changed.connect(count)
	_simple.set("_brick", int(ids[0]))
	var cpu: int = _cpu_us()
	var us: int = Time.get_ticks_usec()
	_simple.call("_take_hold")
	var call_ms: float = (Time.get_ticks_usec() - us) / 1000.0
	var cpu_ms: float = (_cpu_us() - cpu) / 1000.0
	_builder.selection_changed.disconnect(count)
	var stack: Array = _simple.call("hold_stack")
	print("  HOLD stack40: %.1f ms (CPU %.1f), the selection said it changed %d times, %d chosen, %d in the stack" % [
		call_ms, cpu_ms, told[0], _builder.selection.size(), stack.size()])
	_check("a hold on a 40-high stack: the selection said it changed once (%d), all 40 chosen (%d)" % [told[0],
		_builder.selection.size()], told[0] == 1 and _builder.selection.size() == 40 and stack.size() == 40)
	_simple.call("_let_go_of_hold", true)
	await _frames(5)
	# Builder.select_bricks as a click's select_brick would choose: wholes, no
	# locked part, nothing twice.
	_builder.clear_selection()
	_builder.locked[int(ids[3])] = true
	var took: int = _builder.select_bricks(ids.slice(0, 6) + ids.slice(0, 2))
	_check("select_bricks: 6 asked (2 twice, 1 locked): 5 chosen (%d, took %d)" % [_builder.selection.size(), took],
		_builder.selection.size() == 5 and took == 5 and not _builder.selection.has(int(ids[3])))
	_builder.locked.erase(int(ids[3]))
	_builder.clear_selection()


# -- stickers lift with what holds them ------------------------------------------------


func _case_sticker3() -> void:
	if not await _base("3001"):
		return
	var a: int = _lay("3010", 4, 0.0, 0.0)
	var stickers: GDScript = Later.script(&"Stickers")
	var box: AABB = _box_of(a)
	var top: Vector3 = Vector3(box.get_center().x, box.end.y + 40.0, box.get_center().z)
	var face: RefCounted = stickers.face_at(_world, _library, top, Vector3.DOWN, false, Vector3.BACK)
	var s: int = stickers.stick(_builder, STICKER, face, 15) if face != null else 0
	await _laid()
	if not _check("laid: a sticker on a 1 x 4's top (%d; %.0f%% on it; Simple: \"%s\")" % [s, _sticker_on(s) * 100.0,
			str(_simple.call("left_alone", s))], s != 0 and _sticker_on(s) > 0.9):
		return
	var text: String = _text()
	var depth: int = _depth()
	var was: Transform3D = _world.get_brick(s).transform
	var lifted: bool = await _hold_drag(a, _lift_to())
	var moved: bool = not _world.get_brick(s).transform.is_equal_approx(was)
	_check("the 1 x 4 held and lifted: its sticker went with it (moved %s, %.0f%% on a part)" % [str(moved),
		_sticker_on(s) * 100.0], lifted and moved and _sticker_on(s) > 0.9)
	if moved:
		await _undo_back(text, depth, "the lift")
