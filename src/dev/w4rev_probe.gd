## w4rev: an independent review's attacks on walk4 (d2a51ee15): a set's
## version keeping its step bar in Simple (R1), Simple refusing a part that
## reaches into the plate (R4), a double tap on a sub-assembly going in (R2),
## and unedited open/Save byte for byte. Headless, by the layer's own calls
## (memory headless-simple-probe-input). Runs on walk4 and on pre261 alike:
## walk4's own names are asked for with has_method/get, and what walk4 adds
## is printed as "W4" lines to compare between the two runs; checks are
## what must hold on both (no part lost, Undo exact, bytes kept).
##
##   godot --headless --path . --script src/dev/w4rev_probe.gd -- --headless-ok
##   tools/probe.sh w4rev_probe -- --headless-ok
##   tools/probe.sh w4rev_probe -- --headless-ok --case=follow,plate
##
## --case= follow, notset, plate, swap, move, dtap, bytes (all when not said).
## Exits non-zero when a check fails.
extends "res://src/dev/simplereview4_probe.gd"

const CREDIT := "0 !BRICKWORKS CREDIT {\"by\":\"Some Builder\",\"from\":\"LDraw's Official Model Repository\",\"licence\":\"CCAL 2.0\"}"

const SET_MODEL := """0 FILE w4r_set.ldr
@CREDIT@0 A set's version, four steps
0 Name: w4r_set.ldr
1 4 -40 -8 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 1 -40 -32 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 14 -40 -56 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 2 60 -8 40 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
0 NOFILE
"""

## Every tray part, its Specials, and parts whose shape reaches below their
## seat or only touches the plate's top.
const PARTS: Array[String] = ["3005", "3004", "3622", "3010", "3003", "3001", "3024", "3023b", "3710", "3022",
	"3020", "3034", "54200", "3040b", "3039", "3298", "3043", "3665a", "3070b", "3069b", "3068b", "6141", "3062b",
	"3941", "60592c01", "33cc01", "4728", "4600", "4624c01", "3659", "3794b", "15573", "87580", "4032a", "2460",
	"3700", "4070", "99780", "99781", "2429", "85984", "11477", "3747b", "3660a", "60477", "3044b", "98138",
	"87079", "33215", "6121"]

const BYTES_MODELS: Array[String] = ["6054-1.mpd", "358-1.mpd", "346-2.mpd", "6399-1.mpd", "7140-1.mpd",
	"4555-1.mpd", "1484-1.mpd", "10013-1.mpd", "10014-1.mpd", "5540-1.mpd"]


func _probe_name() -> String:
	return "w4rev_probe"


func _run() -> void:
	if not await _start("follow,notset,openover,early,plate,swap,move,dtap,bytes"):
		return
	print("w4rev: walk4 code here: %s" % str(_main.has_method("_steps_in_simple")))
	for one: String in ["follow", "notset", "openover", "early", "plate", "swap", "move", "dtap", "bytes"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"openover":
				await _case_openover()
			"early":
				await _case_early()
			"follow":
				await _case_follow(true)
			"notset":
				await _case_follow(false)
			"plate":
				await _case_plate()
			"swap":
				await _case_swap()
			"move":
				await _case_move()
			"dtap":
				await _case_dtap()
			"bytes":
				await _case_bytes()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _w4(words: String) -> void:
	print("  W4 %s" % words)


# -- helpers ---------------------------------------------------------------------------


## Each part line of [param text]: its file, part, colour, place and step.
func _part_steps(text: String) -> Array:
	var out: Array = []
	var step: int = 0
	var file: String = ""
	for line: String in text.split("\n"):
		var t: String = line.strip_edges()
		if t.begins_with("0 FILE "):
			file = t.substr(7)
			step = 0
		elif t == "0 STEP" or t.begins_with("0 ROTSTEP"):
			step += 1
		elif t.begins_with("1 "):
			var w: PackedStringArray = t.split(" ", false)
			out.append("%s|%s|c%s|%s %s %s|step %d" % [file, w[w.size() - 1], w[1], w[2], w[3], w[4], step])
	return out


func _rec_lines(records: Dictionary) -> Array:
	var out: Array = []
	for id: Variant in records:
		var r: Array = records[id]
		out.append("%s %d %s" % [r[0], r[1], str((r[2] as Transform3D).origin.snapped(Vector3.ONE * 0.01))])
	out.sort()
	return out


func _wait_bar(steps: StepsBar, most: int = 300) -> bool:
	for _n: int in most:
		await process_frame
		if steps.is_playing_back() and not steps.is_starting():
			return true
		if not steps.is_starting() and _n > 40 and not steps.is_playing_back():
			return false
	return steps.is_playing_back()


func _bar_words(steps: StepsBar) -> String:
	var at: Instructions.Step = steps.current_step()
	var slot: Variant = _simple.get("steps_slot")
	return "up %s, in Simple's slot %s, on step %d (authored %d) of %d" % [str(steps.is_playing_back()),
		str(slot != null and steps.get_parent() == slot), at.number if at != null else -1,
		at.authored_step if at != null else -1, steps.steps().size()]


func _lowest(id: int) -> float:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	if brick == null:
		return INF
	var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
	return mesh.lowest_at(brick.transform) if mesh != null else INF


# -- follow / notset (R1) ----------------------------------------------------------------


func _case_follow(credited: bool) -> void:
	var text: String = SET_MODEL.replace("@CREDIT@", CREDIT + "\n" if credited else "")
	var file: String = "w4r_set.ldr" if credited else "w4r_own.ldr"
	await _open_saved(text.replace("w4r_set.ldr", file), file)
	var steps: StepsBar = _main.get("_steps")
	_note2("opened %s: credit %s, %d parts" % [file, str(_store.credit), _world.brick_count()])
	var before: Dictionary = _records()
	await _to_simple()
	var up: bool = await _wait_bar(steps)
	_w4("in Simple: bar %s" % _bar_words(steps))
	# A brick put where the bar shows.
	var shown: Instructions.Step = steps.current_step() if up else null
	var put1: int = await _put("3003", 14, _base_point(0.45, 0.45))
	await _seat_done()
	var b1: BrickWorld.Brick = _world.get_brick(put1)
	_check("a brick put in Simple (%d)" % put1, put1 != 0)
	if b1 == null:
		return
	_w4("put 1 (bar %s): its step %d, the bar's authored step %d; the bar now %s" % [str(up), b1.step,
		shown.authored_step if shown != null else -99, _bar_words(steps)])
	if up and shown != null:
		_check("...it goes in the step the bar shows (%d, shown %d)" % [b1.step, shown.authored_step],
			b1.step == shown.authored_step)
	var t1: Transform3D = b1.transform
	var s1: int = b1.step
	# Undo and Redo, by Simple's buttons.
	await _press_button("undo")
	await _frames(4)
	_check("Undo takes it off", _world.get_brick(put1) == null)
	await _press_button("redo")
	await _frames(4)
	var again: BrickWorld.Brick = _world.get_brick(put1)
	if again == null:
		for brick: BrickWorld.Brick in _world.bricks():
			if brick.part_id == "3003" and brick.color_code == 14:
				again = brick
	_check("Redo puts it back, same place and step (%s, step %d of %d)" % [str(again != null),
		again.step if again != null else -9, s1], again != null and again.transform.is_equal_approx(t1)
		and again.step == s1)
	_w4("after undo/redo the bar %s" % _bar_words(steps))
	# The bar on step 1: a brick put there goes in step 1 and is seen.
	var put2: int = 0
	if up:
		steps.show_step(1)
		await _frames(6)
		var one: Instructions.Step = steps.current_step()
		put2 = await _put("3003", 1, _base_point(-0.45, 0.45))
		await _seat_done()
		var b2: BrickWorld.Brick = _world.get_brick(put2)
		var hidden: bool = b2 != null and (b2.hidden or _builder.lattice.ahead.has(put2))
		_w4("put 2 at step 1 shown (authored %d): its step %d, hidden %s" % [one.authored_step if one != null else -1,
			b2.step if b2 != null else -9, str(hidden)])
		_check("...a brick put on step 1 goes in step 1 and is seen (step %d)" % (b2.step if b2 != null else -9),
			b2 != null and one != null and b2.step == one.authored_step and not hidden)
	# Full and back.
	await _to_full()
	await _frames(20)
	_w4("in Full: bar %s, parent %s" % [_bar_words(steps), str(steps.get_parent().name)])
	if put2 != 0:
		_check("...in Full the brick put on step 1 is seen", not _builder.lattice.ahead.has(put2))
	await _to_simple()
	await _frames(20)
	_w4("Simple again: bar %s" % _bar_words(steps))
	# A step deleted meanwhile (the bar on step 2), then a brick put.
	if steps.is_playing_back():
		steps.show_step(2)
		await _frames(6)
		var said: String = _shell().change_steps("delete", [], steps.current_step())
		await _frames(10)
		_w4("step 2 deleted: \"%s\"; the bar %s" % [said, _bar_words(steps)])
		var now: Instructions.Step = steps.current_step()
		var put3: int = await _put("3003", 2, _base_point(0.45, -0.45))
		await _seat_done()
		var b3: BrickWorld.Brick = _world.get_brick(put3)
		_w4("put 3 after the delete: its step %d, the bar's authored step %d" % [b3.step if b3 != null else -9,
			now.authored_step if now != null else -9])
		if b3 != null and now != null:
			_check("...a brick put after a step delete goes in the step shown (%d, shown %d)" % [b3.step,
				now.authored_step], b3.step == now.authored_step)
		# Moved: the step shown moved later.
		var said2: String = _shell().change_steps("earlier", [], steps.current_step())
		await _frames(10)
		var now2: Instructions.Step = steps.current_step()
		var put4: int = await _put("3003", 4, _base_point(-0.45, -0.45))
		await _seat_done()
		var b4: BrickWorld.Brick = _world.get_brick(put4)
		_w4("step moved earlier: \"%s\"; put 4 its step %d, the bar's %d" % [said2, b4.step if b4 != null else -9,
			now2.authored_step if now2 != null else -9])
		if b4 != null and now2 != null:
			_check("...a brick put after a step move goes in the step shown (%d, shown %d)" % [b4.step,
				now2.authored_step], b4.step == now2.authored_step)
	# Save and reopen: every part in place and colour, each in the step it had.
	var after: Dictionary = _records()
	var stepped: Dictionary = {}
	for id: Variant in after:
		var brick: BrickWorld.Brick = _world.get_brick(int(id))
		stepped["%s %d %s" % [brick.part_id, brick.color_code, str(brick.transform.origin.snapped(Vector3.ONE * 0.01))]] \
			= brick.step
	var own: String = _store.saved_path(_store.title)
	_check("Save in Simple", bool(_main.call("save_model", own)))
	var saved: String = FileAccess.get_file_as_string(own)
	_note2("saved:\n    %s" % "\n    ".join(_part_steps(saved)))
	await _to_full()
	await _open(own)
	var reopened: Dictionary = _records()
	var lost: Array = []
	var have: Array = _rec_lines(reopened)
	for line: String in _rec_lines(before):
		if not line in have:
			lost.append(line)
	_check("reopened: every part before the edits in place and colour (lost %s)" % str(lost), lost.is_empty())
	_check("reopened: every part as it was saved (%d of %d)" % [have.size(), after.size()], have == _rec_lines(after))
	var moved_steps: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var key: String = "%s %d %s" % [brick.part_id, brick.color_code, str(brick.transform.origin.snapped(Vector3.ONE * 0.01))]
		if stepped.has(key) and int(stepped[key]) != brick.step:
			moved_steps.append("%s: %d -> %d" % [key, int(stepped[key]), brick.step])
	_note2("steps after reopen differ from in-app steps: %s" % str(moved_steps))
	if steps.is_playing_back():
		steps.stop()
		await _frames(4)


# -- openover / early (R1) ----------------------------------------------------------------


const OTHER_SET := """0 FILE w4r_other.ldr
@CREDIT@0 Another set's version, two steps
0 Name: w4r_other.ldr
1 15 0 -8 -80 1 0 0 0 1 0 0 0 1 3003.dat
1 15 40 -8 -80 1 0 0 0 1 0 0 0 1 3003.dat
0 STEP
1 0 0 -32 -80 1 0 0 0 1 0 0 0 1 3003.dat
0 STEP
0 NOFILE
"""


## Whether every part the bar's steps name is a part of the model now, and
## every part of the model is in one of them.
func _bar_is_this_model(steps: StepsBar) -> String:
	var named: Dictionary = {}
	for step: Instructions.Step in steps.steps():
		for id: int in step.brick_ids:
			named[id] = true
	var stale: int = 0
	for id: Variant in named:
		if _world.get_brick(int(id)) == null:
			stale += 1
	var missing: int = 0
	for id: Variant in _records():
		if not named.has(id):
			missing += 1
	return "%d steps naming %d parts: %d not in the model, %d of the model's %d in none" % [steps.steps().size(),
		named.size(), stale, missing, _records().size()]


func _case_openover() -> void:
	var steps: StepsBar = _main.get("_steps")
	var other: String = ModelStore.SAVE_DIR + "w4r_other.ldr"
	var out := FileAccess.open(other, FileAccess.WRITE)
	out.store_string(OTHER_SET.replace("@CREDIT@", CREDIT + "\n"))
	out.close()
	# Full: X's timeline up, then Y opened.
	await _open_saved(SET_MODEL.replace("@CREDIT@", CREDIT + "\n").replace("w4r_set.ldr", "w4r_x.ldr"), "w4r_x.ldr")
	_main.call("_toggle_steps")
	await _wait_bar(steps)
	_note2("Full, X's timeline: %s; %s" % [_bar_words(steps), _bar_is_this_model(steps)])
	await _open(other)
	await _frames(30)
	_w4("Full, Y opened over X's timeline: %s; %s" % [_bar_words(steps), _bar_is_this_model(steps)])
	if steps.is_playing_back():
		steps.stop()
		await _frames(4)
	# Simple: X's bar up there, then Y opened in Simple.
	await _open_saved(SET_MODEL.replace("@CREDIT@", CREDIT + "\n").replace("w4r_set.ldr", "w4r_x.ldr"), "w4r_x.ldr")
	await _to_simple()
	await _wait_bar(steps)
	_w4("Simple, X: %s; %s" % [_bar_words(steps), _bar_is_this_model(steps)])
	await _open(other)
	await _frames(30)
	await _wait_bar(steps)
	_w4("Simple, Y opened over X's bar: %s; %s" % [_bar_words(steps), _bar_is_this_model(steps)])
	if steps.is_playing_back():
		var at: Instructions.Step = steps.current_step()
		var put: int = await _put("3003", 4, _base_point(0.45, 0.45))
		await _seat_done()
		var brick: BrickWorld.Brick = _world.get_brick(put)
		_w4("...a brick put there: step %d, the bar's authored step %d" % [brick.step if brick != null else -9,
			at.authored_step if at != null else -9])
		steps.stop()
		await _frames(4)
	await _to_full()


## A part put in Simple while a set's steps are still being worked out.
func _case_early() -> void:
	var steps: StepsBar = _main.get("_steps")
	await _open_saved(SET_MODEL.replace("@CREDIT@", CREDIT + "\n").replace("w4r_set.ldr", "w4r_early.ldr"),
		"w4r_early.ldr")
	_main.call("use_controls", &"simple")
	await _frames(1)
	_w4("into Simple: starting %s, up %s" % [str(steps.is_starting()), str(steps.is_playing_back())])
	var put: int = await _put("3003", 14, _base_point(0.45, 0.45))
	await _seat_done()
	var brick: BrickWorld.Brick = _world.get_brick(put)
	var up: bool = await _wait_bar(steps)
	_w4("a brick put while the steps were worked out: %d, step %d; the bar then (up %s) %s" % [put,
		brick.step if brick != null else -9, str(up), _bar_words(steps)])
	if steps.is_playing_back():
		steps.stop()
		await _frames(4)
	await _to_full()


# -- plate (R4) -------------------------------------------------------------------------


func _case_plate() -> void:
	await _to_simple()
	await _fresh()
	var walk4: bool = _simple.has_method("_into_plate")
	var base: int = await _put("3001", 4, _base_point(0.0, 0.0))
	await _seat_done()
	_check("a 2 x 4 on the plate to put parts on (%d, lowest %.2f)" % [base, _lowest(base)], base != 0)
	var floor_point: Vector2 = _base_point(-0.5, -0.5)
	for part: String in PARTS:
		if _library.mesh_for(part) == null:
			print("  %s: not in the library" % part)
			continue
		for where: String in ["plate", "brick"]:
			var at: Vector2 = floor_point if where == "plate" else _top_point(base)
			var put: int = await _put(part, 1, at)
			await _seat_done()
			var drop: Dictionary = _simple.get("last_drop")
			var ghost: Variant = drop.get("ghost")
			var low: float = _lowest(put) if put != 0 else ((_library.mesh_for(part) as Lbm.PartMesh).lowest_at(ghost)
				if ghost is Transform3D else INF)
			var yaws: Array = []
			if walk4 and ghost is Transform3D:
				for k: int in 4:
					var t: Transform3D = ghost
					yaws.append(bool(_simple.call("_into_plate", part,
						Transform3D(Basis(Vector3.UP, k * PI / 2.0) * t.basis, t.origin))))
			print("  PLATE %-9s on %-5s put %-5s why %-14s lowest %7.2f into_plate(4 yaws) %s" % [part, where,
				str(put != 0), str(drop.get("why", "")), low, str(yaws)])
			if put != 0:
				if walk4 and low <= -1.0:
					_check("W4 %s put on the %s although it reaches %.2f into the plate" % [part, where, low], false)
				await _press_button("undo")
				await _frames(3)
			_simple.call("_put_hand_away")
			await _frames(2)


# -- swap (R4) --------------------------------------------------------------------------


func _case_swap() -> void:
	await _to_simple()
	await _fresh()
	var base: int = await _put("3001", 4, _base_point(0.0, 0.0))
	await _seat_done()
	var brick: BrickWorld.Brick = _world.get_brick(base)
	for part: String in ["3003", "3020", "3010", "99781", "99780", "33215", "6121", "2460", "3794b"]:
		if _library.mesh_for(part) == null:
			continue
		print("  SWAP 3001 on the plate -> %-6s: \"%s\"" % [part, str(_simple.call("_swap_why", brick, part))])
	var top: int = await _put("3001", 1, _top_point(base))
	await _seat_done()
	var on_top: BrickWorld.Brick = _world.get_brick(top)
	if on_top != null:
		for part: String in ["99781", "33215", "3003"]:
			print("  SWAP 3001 on a 3001 -> %-6s: \"%s\"" % [part, str(_simple.call("_swap_why", on_top, part))])


# -- move (R4's siblings: a move, a copy) ------------------------------------------------


func _case_move() -> void:
	await _to_simple()
	await _fresh()
	var base: int = await _put("3001", 4, _base_point(0.0, 0.0))
	await _seat_done()
	var hang: int = await _put("99781", 1, _top_point(base))
	await _seat_done()
	_check("a 1 x 2 down bracket put on the 2 x 4 (%d, lowest %.2f)" % [hang, _lowest(hang)], hang != 0)
	if hang == 0:
		return
	# The same bracket dropped from the tray on the plate: refused on walk4.
	var direct: int = await _put("99781", 1, _base_point(-0.5, 0.5))
	await _seat_done()
	_w4("the bracket from the tray on the plate: put %s, why %s, lowest %.2f" % [str(direct != 0),
		str((_simple.get("last_drop") as Dictionary).get("why", "")), _lowest(direct) if direct != 0 else INF])
	if direct != 0:
		await _press_button("undo")
		await _frames(3)
	# Moved by a finger from the brick onto the plate.
	var from: Vector2 = _point_on(hang)
	var to: Vector2 = _base_point(0.5, 0.5)
	_simple.call("_press", from, 0)
	for n: int in range(1, 11):
		_simple.call("_drag", from.lerp(to, n / 10.0))
		await _frames(1)
	_simple.call("_release", to)
	await _frames(4)
	await _seat_done()
	var moved: Dictionary = _simple.get("last_drop")
	_w4("the bracket moved off the brick onto the plate: why %s, put %s, its lowest now %.2f" % [
		str(moved.get("why", "")), str(moved.get("put", [])), _lowest(hang)])
	if _simple.has_method("_into_plate"):
		_check("W4 a part moved onto the plate is refused as a drop is (lowest %.2f)" % _lowest(hang),
			_lowest(hang) > -1.0)
	# A copy of it put down on the plate.
	if _lowest(hang) <= -1.0:
		await _press_button("undo")
		await _frames(4)
	_simple.call("_pick", [hang])
	await _frames(2)
	var copied: int = int(_simple.call("copy_selected"))
	await _frames(4)
	var carrying: bool = _builder.is_carrying()
	var count_was: int = _world.brick_count()
	if carrying:
		_simple.call("_press", _base_point(-0.5, -0.5), 0)
		_simple.call("_release", _base_point(-0.5, -0.5))
		await _frames(4)
	var lowest_copy: float = INF
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == "99781" and brick.id != hang:
			lowest_copy = minf(lowest_copy, _lowest(brick.id))
	_w4("Copy of the bracket (%d, in hand %s), put down by a tap on the plate: parts %d -> %d, the copy's lowest %.2f"
		% [copied, str(carrying), count_was, _world.brick_count(), lowest_copy])
	if _simple.has_method("_into_plate"):
		_check("W4 a copy put down on the plate is refused as a drop is (lowest %.2f)" % lowest_copy,
			lowest_copy > -1.0)


# -- dtap (R2's double tap) ---------------------------------------------------------------


func _case_dtap() -> void:
	await _from_full_open()
	await _frames(10)
	if _phone == null:
		print("  no phone shell: skipped")
		return
	var blue: int = _id_where(func(b: BrickWorld.Brick) -> bool: return b.color_code == 1 and b.group.is_empty())
	var wing_part: int = _id_where(func(b: BrickWorld.Brick) -> bool: return not Assemblies.path_of(b).is_empty())
	_verbs.set_mode("select")
	_builder.clear_selection()
	_builder.select_brick(blue, false)
	await _frames(2)
	var t0: Transform3D = _world.get_brick(blue).transform
	var at: Vector2 = _camera.unproject_position(_box_of(blue).get_center() + Vector3(0, 12, 0))
	_note2("plain part %d under its point: %d" % [blue, _verbs.brick_at(at)])
	_phone.call("_double_tapped", at)
	await _frames(4)
	var turned: bool = not _world.get_brick(blue).transform.basis.is_equal_approx(t0.basis)
	_check("a double tap on a plain part still turns it", turned)
	# A part of a sub-assembly, the whole of it selected as a tap selects it.
	var path: String = Assemblies.path_of(_world.get_brick(wing_part))
	var whole: PackedInt64Array = _verbs.assemblies.ids_under(path)
	_builder.clear_selection()
	for id: int in whole:
		_builder.selection[id] = true
	_builder.selection_changed.emit(_builder.selection.size())
	await _frames(2)
	var w0: Transform3D = _world.get_brick(wing_part).transform
	var wat: Vector2 = _camera.unproject_position(_box_of(wing_part).get_center() + Vector3(0, 12, 0))
	_note2("sub-assembly %s (%d parts) selected: %s; under its point %d" % [path, whole.size(),
		_verbs.assemblies.selected_assembly(), _verbs.brick_at(wat)])
	_phone.call("_double_tapped", wat)
	await _frames(4)
	_w4("a double tap on the sub-assembly: entered \"%s\", turned %s" % [_verbs.assemblies.entered,
		str(not _world.get_brick(wing_part).transform.basis.is_equal_approx(w0.basis))])
	if not _verbs.assemblies.entered.is_empty():
		# Inside: a plain part double tapped turns.
		_builder.clear_selection()
		_builder.select_brick(wing_part, false)
		await _frames(2)
		var i0: Transform3D = _world.get_brick(wing_part).transform
		_phone.call("_double_tapped", wat)
		await _frames(4)
		_w4("inside, a double tap on one of its parts: turned %s, entered \"%s\"" % [
			str(not _world.get_brick(wing_part).transform.basis.is_equal_approx(i0.basis)), _verbs.assemblies.entered])
		_verbs.leave_assembly()
		await _frames(2)


# -- bytes ------------------------------------------------------------------------------


func _case_bytes() -> void:
	var omr: String = ProjectSettings.globalize_path("res://vendor/omr/files/")
	for name: String in BYTES_MODELS:
		var source: String = FileAccess.get_file_as_string(omr + name)
		if source.is_empty():
			print("  %s: not found" % name)
			continue
		# A set's version: the CREDIT line after the first line, as Make your
		# own version writes one.
		var cut: int = source.find("\n")
		var text: String = source.substr(0, cut + 1) + CREDIT + "\n" + source.substr(cut + 1)
		var file: String = "w4r_" + name
		var path: String = await _open_saved(text, file)
		var bytes0: PackedByteArray = FileAccess.get_file_as_bytes(path)
		await _to_simple()
		var steps: StepsBar = _main.get("_steps")
		var up: bool = await _wait_bar(steps, 900)
		var own: String = _store.saved_path(_store.title)
		var saved_in_simple: bool = bool(_main.call("save_model", own))
		var bytes1: PackedByteArray = FileAccess.get_file_as_bytes(own)
		await _to_full()
		await _frames(10)
		var saved_in_full: bool = bool(_main.call("save_model", own))
		var bytes2: PackedByteArray = FileAccess.get_file_as_bytes(own)
		_w4("%s: bar up in Simple %s (%s)" % [name, str(up), _bar_words(steps)])
		print("  BYTES %s: %d parts, file %d bytes md5 %s; Save in Simple %s %d md5 %s; Save in Full %s %d md5 %s" % [
			name, _world.brick_count(), bytes0.size(), bytes0.get_string_from_utf8().md5_text(),
			str(saved_in_simple), bytes1.size(), bytes1.get_string_from_utf8().md5_text(), str(saved_in_full),
			bytes2.size(), bytes2.get_string_from_utf8().md5_text()])
		_check("%s unedited: Save in Simple writes the file's bytes" % name, bytes1 == bytes0)
		_check("%s unedited: Save in Full after Simple writes the file's bytes" % name, bytes2 == bytes0)
		if steps.is_playing_back():
			steps.stop()
			await _frames(4)
		# Opened while Simple is up (ModelBar.opened then shows its steps).
		await _to_simple()
		await _open(path)
		var up2: bool = await _wait_bar(steps, 900)
		var saved3: bool = bool(_main.call("save_model", own))
		var bytes3: PackedByteArray = FileAccess.get_file_as_bytes(own)
		_w4("%s opened in Simple: bar up %s" % [name, str(up2)])
		_check("%s opened in Simple, unedited: Save writes the file's bytes (%s %d)" % [name, str(saved3),
			bytes3.size()], bytes3 == bytes0)
		if steps.is_playing_back():
			steps.stop()
			await _frames(4)
		await _to_full()
