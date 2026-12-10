## Connect (docs/APP_UX.md, B2): a point on the part, then the point it goes
## on, driven as a person drives it: keys and clicks sent as input events
## against the real scene, each action counted as the walk counts them (a
## click, a key, an aim of the pointer somewhere new, each one).
##
##   godot --path . --resolution 1400x900 --script src/dev/connect_probe.gd [-- only=SECTION,…]
##
## SECTION is column (8841-1's 1 x 16 column on its two pins: the bar, 6
## actions or fewer, and the same aim without Connect), turned (a 1 x 16 by
## its fourth hole onto an axle through a brick turned 30° and tilted 25°:
## any part at any angle, R about the joint), model (the toolbar's Connect on a part
## already down: moved by its point in one undo, and Esc puts it back), walk
## (the joint parts of the 25 of 8841-1 that docs/CADTASK.md section 9
## built, each by Connect, and that walk's actions a part with them).
## PROBE_SIZE=1280x720 runs it at the smaller window. Pictures go to
## shots/connect/WxH/.
extends SceneTree

const SETS := "res://vendor/omr/files/"
const BALANCE := "8841-1_Balance.mpd"
const EXACT_PLACE := 0.05
const EXACT_TURN := 0.002
## T and R on a joint as the build flow presses them (cad_task_flow.mjs,
## ON_JOINT_KEYS): each way on first, then each again turned.
const FLOW_KEYS := [KEY_T, KEY_T, KEY_T, KEY_T, KEY_R, KEY_R, KEY_R, KEY_R, KEY_T, KEY_T,
	KEY_T, KEY_T, KEY_R, KEY_R, KEY_T, KEY_T, KEY_T, KEY_T, KEY_R, KEY_R, KEY_R, KEY_R, KEY_T,
	KEY_T, KEY_T]
## Section 9's run of 8841-1 (bench/results/wholeset2-2026-10-18/after3/8841,
## 25 parts, 744 actions, 29.76 a part): its joint parts by their place in
## the file, each with the actions the run spent on it and, of those, what
## taking it and its colour cost (the search's click, Ctrl+A, the number
## typed, the tile's click; a swatch's click; a colour typed by name), which
## Connect does not change.
const WALK_ACTIONS := 744
const WALK_PARTS := 25
const WALK_JOINTS := {17: [16, 8], 18: [14, 8], 19: [20, 8], 20: [14, 8], 21: [258, 8],
	22: [18, 8], 23: [23, 18], 24: [4, 0], 25: [55, 7]}

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _camera: CadCamera
var _library: PartLibrary
var _store: ModelStore
var _shell: Shell
var _verbs: EditVerbs
var _acts: Dictionary = {}


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_camera = _main.get("_camera")
	_library = _main.get("_library")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_verbs = _main.get("_verbs")
	print("  window %s" % DisplayServer.window_get_size())
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.substr(5)
	for section: String in ["column", "turned", "through", "model", "walk"]:
		if only.is_empty() or section in only.split(","):
			print("  -- %s" % section)
			await _rest()
			await call("_" + section)
	await _rest()
	print("")
	print("connect: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## Nothing in hand, nothing selected, the Select tool, and the model empty.
func _rest() -> void:
	if _verbs.mode == "connect":
		await _key(KEY_ESCAPE)
	_verbs.set_mode("select")
	_builder.clear_selection()
	_main.call("clear_model")
	await _frames(6)


# -- the column: 8841-1's 1 x 16 on its two pins ----------------------------------


func _column() -> void:
	var truth: Array = await _truth_of(BALANCE)
	var index: int = 21
	_check("8841-1's part 21 is the 1 x 16 column (%s)" % truth[index - 1][0],
		str(truth[index - 1][0]) == "3703")
	var want: Transform3D = truth[index - 1][2]
	await _lay(truth, index)
	var pair: Array = _goes_on(truth[index - 1][0], want)
	if pair.is_empty():
		_check("the column has a hole on a pin where the file has it", false)
		return
	var end_index: int = pair[0]
	var site: JointSnap.End = pair[1]
	await _look_at_joint(site, want, truth[index - 1][0])
	var at: Vector2 = _aim_for(site, _end_at(truth[index - 1][0], end_index, want))

	# Without Connect, as the build flow aims it: at the pin, then T and R.
	_count_from()
	await _hold(truth[index - 1][0], int(truth[index - 1][1]))
	await _act_move(at)
	var presses: int = -1
	for n: int in FLOW_KEYS.size() + 1:
		if _exact_ghost(want):
			presses = n
			break
		if n < FLOW_KEYS.size():
			await _act_key(FLOW_KEYS[n])
			await _move(at + Vector2(0, 1))
			await _move(at)
	print("    without Connect: %s" % ("on its place after %d presses of T and R" % presses
		if presses >= 0 else "not on its place after the build flow's %d presses of T and R"
		% FLOW_KEYS.size()))
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _shot("column_before")

	# With Connect: taken, aimed, N, its end hole, the pin.
	_count_from()
	var depth: int = _builder.history_depth()
	var count: int = _count()
	await _hold(truth[index - 1][0], int(truth[index - 1][1]))
	await _act_move(at)
	await _act_key(KEY_N)
	_check("N offers the column's points (%s, %d of them)" % [_verbs.connect_tool.stage,
		_verbs.connect_tool.points.size()], _verbs.connect_tool.stage == "point"
		and _verbs.connect_tool.points.size() >= 15)
	_check("each point in sight is drawn (%d of %d)" % [_verbs.connect_tool.drawn(),
		_verbs.connect_tool.points.size()], _verbs.connect_tool.drawn() >= 15)
	await _shot("column_points")
	var on: Vector2 = _point_on_screen(end_index)
	await _move(on)
	_check("the end hole lights under the pointer (%d)" % _verbs.connect_tool.lit,
		_verbs.connect_tool.lit == end_index)
	await _act_click(on)
	_check("a click picks it: aiming by that hole alone (%s)" % _verbs.connect_tool.stage,
		_verbs.connect_tool.stage == "aim" and _builder.connect_end
		== _verbs.connect_tool.points[end_index])
	_check("the click on a point put nothing down (%d parts)" % _count(), _count() == count)
	await _act_move(at)
	var turns: int = await _turn_onto(want, at)
	_check("the ghost stands where the file has the column, %d presses of T and R (%s)"
		% [turns, _ldr_of(_builder.ghost_transform())], _exact_ghost(want))
	_check("the hole picked is on the pin: %.3f LDU off its line" % _off_line(
		_end_at(truth[index - 1][0], end_index, _builder.ghost_transform()).at, site),
		_off_line(_end_at(truth[index - 1][0], end_index, _builder.ghost_transform()).at,
		site) < 0.05)
	await _shot("column_aimed")
	await _act_click(at)
	var put: BrickWorld.Brick = _newest()
	_check("a click puts it down where the file has it (%s)" % (_ldr_of(put.transform)
		if put != null else "nothing"), put != null and _near(put.transform, want))
	_check("the column on in %d actions from the bin (bar: 6) — %s" % [_total(), _acts],
		_total() <= 6)
	_check("one Connect is one step to undo (%d)" % (_builder.history_depth() - depth),
		_builder.history_depth() - depth == 1)
	await _shot("column_after")
	await _key(KEY_Z, true)
	_check("one undo takes it off (%d parts)" % _count(), _count() == count)
	await _key(KEY_Z, true, true)
	_check("and redo puts it back (%d parts)" % _count(), _count() == count + 1)

	# Another hole picked puts it on the pin by that one: the point says where.
	await _move(at)
	await _key(KEY_N)
	var other: int = _other_hole(truth[index - 1][0], end_index)
	await _click(_point_on_screen(other))
	await _move(at + Vector2(0, 1))
	await _move(at)
	var by_other: Transform3D = _builder.ghost_transform()
	_check("by another hole (%d) the ghost is on the pin by that one: %.3f LDU off, %.0f LDU from the first's place"
		% [other, _off_line(_end_at(truth[index - 1][0], other, by_other).at, site),
		by_other.origin.distance_to(want.origin)],
		_off_line(_end_at(truth[index - 1][0], other, by_other).at, site) < 0.05
		and by_other.origin.distance_to(want.origin) > 19.0)
	await _key(KEY_ESCAPE)
	_check("Esc leaves Connect with the column still in hand (%s)" % _verbs.mode,
		_verbs.mode == "place" and _builder.connect_end == null)


# -- any part at any angle ---------------------------------------------------------


func _turned() -> void:
	_main.call("clear_model")
	await _frames(4)
	var turn := Basis(Vector3.UP, deg_to_rad(30.0)) * Basis(Vector3.RIGHT, deg_to_rad(25.0))
	var brick_at := Transform3D(turn, Vector3(0, 400, 0))
	var brick: int = _world.add_brick("3701", 4, brick_at)
	_builder.register(brick, "3701", brick_at)
	var holes: Array = JointSnap.ends_of(_library.mesh_for("3701")).filter(
		func(end: JointSnap.End) -> bool: return end.kind == "pin_hole")
	holes.sort_custom(func(a: JointSnap.End, b: JointSnap.End) -> bool: return a.at.x < b.at.x)
	var hole: JointSnap.End = (holes[holes.size() / 2] as JointSnap.End).placed(brick_at, brick)
	# An axle through its middle hole, as JointSnap seats one: the column's
	# hole goes on it anywhere along it.
	var axle_end: JointSnap.End = JointSnap.ends_of(_library.mesh_for("3706"))[0]
	var axle_at: Transform3D = JointSnap.pose(axle_end, hole, 1, 0.0, 0.0, Basis.IDENTITY)
	var axle: int = _world.add_brick("3706", 0, axle_at)
	_builder.register(axle, "3706", axle_at)
	var site: JointSnap.End = null
	for end: JointSnap.End in JointSnap.ends_of(_library.mesh_for("3706")):
		var placed: JointSnap.End = end.placed(axle_at, axle)
		if site == null or placed.at.distance_to(hole.at) > site.at.distance_to(hole.at):
			site = placed
	# Aimed half way along what stands out of the brick.
	var along: Vector3 = site.at - site.axis * (site.back * 0.4)
	_camera.frame(AABB(brick_at.origin - Vector3(80, 80, 80), Vector3(160, 160, 160)), 1.4)
	_camera.look_from((site.axis + Vector3(0.3, 0.5, 0.2)).normalized())
	await _frames(40)

	_count_from()
	await _hold("3703", 1)
	var aim: Vector2 = _screen(along)
	await _act_move(aim)
	await _act_key(KEY_N)
	var fourth: int = _nth_hole("3703", 3)
	await _act_click(_point_on_screen(fourth))
	await _act_move(aim)
	var ghost: Transform3D = _builder.ghost_transform()
	var mine: JointSnap.End = _end_at("3703", fourth, ghost)
	_check("by its fourth hole on an axle in a brick turned 30° and tilted 25°: %.3f LDU off the axle's line, square to it by %.4f"
		% [_off_line(mine.at, site), absf(mine.axis.dot(site.axis))],
		_builder.is_on_joint() and _off_line(mine.at, site) < 0.05
		and absf(mine.axis.dot(site.axis)) > 0.999)
	_check("and it has room there", _builder.can_place())
	# Its words name the keys as they are: Connect is S under Mecabricks'.
	var keys_were: String = Keymap.preset()
	Keymap.use("mecabricks")
	var told: String = _verbs.hint()
	var named: String = "%s turns it about the joint · %s the other way on · %s another point" % [
		Keymap.listed("rotate_held"), Keymap.listed("tip_held"), Keymap.listed("mode_connect")]
	var connect_key: String = Keymap.listed("mode_connect")
	Keymap.use(keys_were)
	_check("under Mecabricks' keys its words name %s for another point (\"%s\")" % [connect_key, told],
		connect_key == "S" and told.contains(named))
	await _shot("turned_aimed")
	await _act_key(KEY_R)
	await _move(aim + Vector2(0, 1))
	await _move(aim)
	var swung: Transform3D = _builder.ghost_transform()
	var after_r: JointSnap.End = _end_at("3703", fourth, swung)
	var degrees: float = rad_to_deg(Quaternion(ghost.basis.orthonormalized()).angle_to(
		Quaternion(swung.basis.orthonormalized())))
	_check("R turns it %.1f° about the joint, the hole still on the axle (%.3f off)"
		% [degrees, _off_line(after_r.at, site)], degrees > 1.0 and _off_line(after_r.at, site) < 0.05)
	var depth: int = _builder.history_depth()
	await _act_click(aim)
	var put: BrickWorld.Brick = _newest()
	_check("a click puts it down as the ghost stood (%s)" % (_ldr_of(put.transform)
		if put != null else "nothing"), put != null and put.part_id == "3703"
		and _near(put.transform, swung))
	_check("in %d actions from the bin — %s; one step to undo (%d)" % [_total(), _acts,
		_builder.history_depth() - depth], _builder.history_depth() - depth == 1)
	await _shot("turned_after")


# -- a long pin through two holes, a wheel on either end of an axle ----------------


func _through() -> void:
	_main.call("clear_model")
	await _frames(4)
	var turn := Basis(Vector3.UP, deg_to_rad(30.0)) * Basis(Vector3.RIGHT, deg_to_rad(25.0))
	var middle: JointSnap.End = _middle_hole("3701")
	var along: Vector3 = (turn * middle.axis).normalized()
	# Two 1 x 4s face to face, their middle holes in line.
	var holes: Array = []
	for n: int in 2:
		var at := Transform3D(turn, Vector3(0, 400, 0) + along * 20.0 * n)
		var id: int = _world.add_brick("3701", 4, at)
		_builder.register(id, "3701", at)
		holes.append(middle.placed(at, id))
	var front: JointSnap.End = holes[0]
	_camera.frame(AABB(front.at - Vector3(70, 70, 70), Vector3(140, 140, 140)), 1.4)
	_camera.look_from((-along + Vector3(0.2, 0.5, 0.15)).normalized())
	await _frames(40)
	var pins: Array = JointSnap.ends_for(_library, "6558")
	var pin_end: int = 0
	_count_from()
	await _hold("6558", 0)
	var aim: Vector2 = _screen(front.at)
	await _act_move(aim)
	await _act_key(KEY_N)
	await _act_click(_point_on_screen(pin_end))
	await _act_move(aim)
	# From one tip to the other: the 3L pin's whole length.
	var tips_at: Array = []
	for end: JointSnap.End in pins:
		if end.kind == "pin":
			var placed: JointSnap.End = end.placed(_builder.ghost_transform(), 0)
			tips_at.append(placed.at + placed.axis * placed.reach)
	var gaps: Array = holes.map(func(hole: JointSnap.End) -> float:
		return hole.at.distance_to(Geometry3D.get_closest_point_to_segment(hole.at, tips_at[0],
			tips_at[1])))
	_check("a 3L pin by an end, pointed at the front hole of two 1 x 4s turned 30° and tilted 25°: through both (%.3f, %.3f LDU off its line), joining both (%d)"
		% [gaps[0], gaps[1], _builder.call("_joins_made", _builder.ghost_transform())],
		_builder.is_on_joint() and gaps[0] < 0.05 and gaps[1] < 0.05 and _builder.can_place()
		and int(_builder.call("_joins_made", _builder.ghost_transform())) == 2)
	var depth: int = _builder.history_depth()
	await _act_click(aim)
	_check("put down in %d actions from the bin, one step to undo (%d)" % [_total(),
		_builder.history_depth() - depth], _newest() != null and _newest().part_id == "6558"
		and _builder.history_depth() - depth == 1)
	await _shot("through_pin")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)

	# An axle through a 1 x 4 turned and tilted, its middle in the hole: the
	# belt wheel by its hole onto each end of it, where it is pointed at.
	_main.call("clear_model")
	await _frames(4)
	var brick_at := Transform3D(turn, Vector3(0, 400, 0))
	var brick: int = _world.add_brick("3701", 4, brick_at)
	_builder.register(brick, "3701", brick_at)
	var hole: JointSnap.End = middle.placed(brick_at, brick)
	var tips: Array = JointSnap.ends_of(_library.mesh_for("3706")).filter(
		func(end: JointSnap.End) -> bool: return end.kind == "axle")
	var axle_at: Transform3D = JointSnap.pose(tips[0], hole, 1, 0.0, 0.0, Basis.IDENTITY)
	var ends_now: Array = tips.map(func(end: JointSnap.End) -> Vector3: return axle_at * end.at)
	axle_at.origin += hole.at - (ends_now[0] + ends_now[1]) * 0.5
	var axle: int = _world.add_brick("3706", 0, axle_at)
	_builder.register(axle, "3706", axle_at)
	_camera.frame(AABB(hole.at - Vector3(90, 90, 90), Vector3(180, 180, 180)), 1.2)
	_camera.look_from((along.cross(Vector3.UP).normalized() + Vector3(0.0, 1.2, 0.0)).normalized())
	await _frames(40)
	var wheel: Array = JointSnap.ends_for(_library, "4185a")
	var by: int = -1
	for n: int in wheel.size():
		if (wheel[n] as JointSnap.End).kind == "axle_hole":
			by = n
	for tip_end: JointSnap.End in tips:
		var end_at: JointSnap.End = tip_end.placed(axle_at, axle)
		var near_tip: Vector3 = end_at.at - end_at.axis * 18.0
		await _hold("4185a", 7)
		var at: Vector2 = _screen(near_tip)
		await _move(at)
		await _key(KEY_N)
		await _click(_point_on_screen(by))
		await _move(at)
		var on: JointSnap.End = _end_at("4185a", by, _builder.ghost_transform())
		var out: float = (on.at - hole.at).dot(end_at.axis)
		_check("the belt wheel by its hole on the end of the axle pointed at: %.3f LDU off its line, %.0f LDU out from the brick toward that end"
			% [_off_line(on.at, end_at), out], _builder.is_on_joint()
			and _off_line(on.at, end_at) < 0.05 and out > 20.0 and _builder.can_place())
		await _click(at)
		await _key(KEY_ESCAPE)
		await _key(KEY_ESCAPE)
	await _shot("through_wheels")


## Of [param part]'s pin holes along its length, the middle one, in its own frame.
func _middle_hole(part: String) -> JointSnap.End:
	var holes: Array = JointSnap.ends_of(_library.mesh_for(part)).filter(
		func(end: JointSnap.End) -> bool: return end.kind == "pin_hole")
	holes.sort_custom(func(a: JointSnap.End, b: JointSnap.End) -> bool: return a.at.x < b.at.x)
	return holes[holes.size() / 2]


# -- the toolbar's Connect on a part already down ------------------------------


func _model() -> void:
	var truth: Array = await _truth_of(BALANCE)
	var index: int = 21
	var want: Transform3D = truth[index - 1][2]
	await _lay(truth, index)
	var pair: Array = _goes_on("3703", want)
	var end_index: int = pair[0]
	var site: JointSnap.End = pair[1]
	# The column lying on the floor in front of the balance, as a person
	# puts one down to pick it up again.
	var lying := Transform3D(Basis.IDENTITY, Vector3(want.origin.x - 10, 24, want.origin.z + 120))
	lying.origin = BrickLattice.to_ldu(BrickLattice.to_cell(lying.origin))
	var column: int = _world.add_brick("3703", 1, lying)
	_builder.register(column, "3703", lying)
	await _look_at_joint(site, want, "3703")
	_camera.frame((AABB(want.origin, Vector3.ZERO).expand(lying.origin)).grow(120.0), 1.3)
	_camera.look_from(Vector3(0.45, 0.6, 0.66).normalized())
	await _frames(40)
	var count: int = _count()
	var depth: int = _builder.history_depth()
	var held: String = _builder.held_part

	# Esc first: taken off and put back where it was.
	# The studio's tool bar under the app bar, the one a person sees
	# (src/ui/studio/tool_bar.gd). Shell.toolbar is the registry's old row,
	# made out of sight when first asked for (buildlazy, 12-08): its Connect
	# was pressed where nothing is drawn, and the tool never came on (reds11).
	var frame: Node = _main.get("_frame")
	var bar: Node = frame.get("tool_bar") if frame != null else null
	var button: Button = (bar.get("buttons") as Dictionary).get("mode_connect") if bar != null else null
	_check("the tool bar shows Connect", button != null and button.is_visible_in_tree())
	if button == null or not button.is_visible_in_tree():
		return
	await _click(button.get_global_rect().get_center())
	_check("the tool is on, waiting for a part (%s, %s)" % [_verbs.mode,
		_verbs.connect_tool.stage], _verbs.mode == "connect" and _verbs.connect_tool.stage == "part")
	var on_column: Vector2 = _screen((lying * _library.mesh_for("3703").bounds).get_center()
		+ Vector3(0, 12, 0))
	await _click(on_column)
	# In hand, it is still the model's where it stood, drawn nowhere (handkeep2:
	# up to then a lift took it off the model).
	_check("a click on the column takes it into hand where it stands, its points offered (%s)"
		% _verbs.connect_tool.stage, _verbs.connect_tool.stage == "point"
		and _world.get_brick(column) != null and _world.in_hand(column)
		and _near(_builder.ghost_transform(), lying))
	await _shot("model_points")
	await _key(KEY_ESCAPE)
	var back: BrickWorld.Brick = _newest()
	_check("Esc puts it back where it was (%s), the history as it was (%d)" % [
		_ldr_of(back.transform) if back != null else "nothing",
		_builder.history_depth() - depth], _count() == count and back != null
		and _near(back.transform, lying) and _builder.history_depth() == depth)

	# Then moved by its end hole onto the pin.
	_count_from()
	await _act_click(button.get_global_rect().get_center())
	await _act_click(on_column)
	await _act_click(_point_on_screen(end_index))
	var at: Vector2 = _aim_for(site, _end_at("3703", end_index, want))
	await _act_move(at)
	var turns: int = await _turn_onto(want, at)
	await _act_click(at)
	var moved: BrickWorld.Brick = _newest()
	_check("moved onto its pins by its end hole (%s), %d presses" % [_ldr_of(moved.transform)
		if moved != null else "nothing", turns], moved != null and _near(moved.transform, want)
		and _count() == count)
	_check("in %d actions — %s; one step to undo (%d)" % [_total(), _acts,
		_builder.history_depth() - depth], _builder.history_depth() - depth == 1)
	_check("the tool waits for the next part, nothing in hand (%s)"
		% _verbs.connect_tool.stage, _verbs.connect_tool.stage == "part"
		and not _builder.has_preview())
	await _shot("model_after")
	await _key(KEY_Z, true)
	var undone: BrickWorld.Brick = _newest()
	_check("one undo puts it back on the floor (%s)" % (_ldr_of(undone.transform)
		if undone != null else "nothing"), undone != null and _near(undone.transform, lying)
		and _count() == count and _builder.history_depth() == depth)
	await _key(KEY_ESCAPE)
	_check("Esc leaves the tool for Select (%s)" % _verbs.mode, _verbs.mode == "select")
	if held != "3703":
		print("    in hand after: %s (was %s)" % [_builder.held_part, held])


# -- the walk: 8841-1's joint parts of section 9's 25, each by Connect -------------


func _walk() -> void:
	var truth: Array = await _truth_of(BALANCE)
	var rows: Array = []
	var spent: int = 0
	var modelled: int = WALK_ACTIONS
	for index: int in WALK_JOINTS:
		var part: String = truth[index - 1][0]
		var want: Transform3D = truth[index - 1][2]
		await _lay(truth, index)
		var pair: Array = _goes_on(part, want)
		if pair.is_empty():
			_check("8841-1 #%d %s goes on a joint where the file has it" % [index, part], false)
			continue
		var end_index: int = pair[0]
		var site: JointSnap.End = pair[1]
		await _look_at_joint(site, want, part, _meeting(site, _end_at(part, end_index, want)))
		# Of a pin through two holes, by the half in the hole in sight.
		pair = _goes_on(part, want, _camera.global_position)
		end_index = pair[0]
		site = pair[1]
		var kind: String = (JointSnap.ends_for(_library, part)[end_index] as JointSnap.End).kind
		_count_from()
		await _hold(part, int(truth[index - 1][1]))
		var at: Vector2 = _aim_for(site, _end_at(part, end_index, want))
		await _act_move(at)
		await _act_key(KEY_N)
		var on: Vector2 = _point_on_screen(end_index)
		await _move(on)
		var picked: bool = _verbs.connect_tool.lit == end_index
		await _act_click(on)
		await _act_move(at)
		var turns: int = await _turn_onto(want, at)
		var exact: bool = _exact_ghost(want)
		# Its turn kept as the hand drifts along the axle, uncounted: a belt
		# wheel over the middle of the axle went onto the axle's other end at
		# a pixel's move, which undid what R had chosen (connectfix). The walk
		# had passed only by where its pixel fell.
		if index == 25:
			var drift: Array = await _drift_along(site, at)
			_check("8841-1 #25 %s keeps its turn as the pointer drifts along the axle: turned otherwise at %d of %d places on it"
				% [part, drift[0], drift[1]], exact and drift[1] >= DRIFT and drift[0] == 0)
			await _again(at)
			exact = _exact_ghost(want)
		if exact:
			await _act_click(at)
		var put: BrickWorld.Brick = _newest() if exact else null
		exact = put != null and put.part_id == part and _near(put.transform, want)
		await _key(KEY_ESCAPE)
		await _key(KEY_ESCAPE)
		# The two Connect once missed: a pin into the back of a beam with
		# another in front, in from the face pointed at with no T (not on
		# through to the beam in front), and the belt wheel by its hole on
		# the axle (not over a half pin all inside the brick behind it).
		if index == 17 or index == 25:
			_check("8841-1 #%d %s by its %s goes on where the file has it, in %d actions, %d of them T and R (%s)"
				% [index, part, kind, _total(), turns, _ldr_of(put.transform) if put != null
				else _ldr_of(_builder.ghost_transform())], exact and (index != 17 or turns == 0))
		var flow: Array = WALK_JOINTS[index]
		# Where Connect did not bring it to the file's place, the run's own.
		# The tile's click is in the run's cost of taking it ([1]), so the
		# click _hold counts is not added again.
		var with_connect: int = int(flow[1]) + _total() - 1 if exact else 1 << 20
		# A person reaches for Connect where it saves something: a pin goes
		# in either end alike.
		var used: int = mini(int(flow[0]), with_connect)
		modelled += used - int(flow[0])
		spent += _total()
		rows.append({"index": index, "part": part, "acts": _total(), "turns": turns,
			"lit": picked, "exact": exact, "flow": flow[0], "walk": used})
		print("    8841-1 #%d %s by its %s on the %s of %s: %s in %d actions (%d of them T and R%s); the run took %d, with Connect %d, so %d"
			% [index, part, kind, site.kind,
			_world.get_brick(site.brick).part_id if _world.get_brick(site.brick) != null else "?",
			"exact" if exact else "not where the file has it", _total(), turns,
			"" if picked else ", the point not lit under the pointer", int(flow[0]),
			with_connect if exact else -1, used])
	var path: String = ProjectSettings.globalize_path("res://shots/connect/walk.json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(rows, " "))
	file.close()
	var per_part: float = float(modelled) / WALK_PARTS
	_check("the walk's 25 parts with these by Connect: %d actions, %.2f a part (bar: 18; the run %.2f)"
		% [modelled, per_part, float(WALK_ACTIONS) / WALK_PARTS], per_part <= 18.0)
	print("    (the run's own count for its other parts, these %d by Connect as measured here, %d actions in all from the bin)"
		% [rows.size(), spent])


# -- what a person aims at -------------------------------------------------------


## Parts 1 to [param index] - 1 down as the file has them, nothing selected.
func _lay(truth: Array, index: int) -> void:
	await _rest()
	for n: int in index - 1:
		var id: int = _world.add_brick(truth[n][0], truth[n][1], truth[n][2])
		_builder.register(id, truth[n][0], truth[n][2])
	_builder.clear_selection()
	await _frames(6)


## The point of [param part] that, where the file has it at [param want], is on
## a joint of a part down, and that joint: [index in its points, site], the
## nearest the joint's line first and then a pin's or axle's middle nearest
## the hole's; of a pin through two holes alike, the hole nearer [param eye].
## [] for none.
func _goes_on(part: String, want: Transform3D, eye: Vector3 = Vector3.INF) -> Array:
	var best: Array = []
	var best_off: float = INF
	var ends: Array = JointSnap.ends_for(_library, part)
	for n: int in ends.size():
		var mine: JointSnap.End = (ends[n] as JointSnap.End).placed(want, 0)
		for site: JointSnap.End in JointSnap.sites_in(_world, _library):
			if not JointSnap.mates(ends[n], site) or absf(mine.axis.dot(site.axis)) < 0.999:
				continue
			var off: float = _off_line(mine.at, site)
			if off > 2.0:
				continue
			# The half of a pin that is in the hole, not the half out of it,
			# and a wheel by its hole on the axle, not by one over a half pin
			# that is all inside the brick behind it.
			off += _gap(mine, site) * 0.01
			if eye != Vector3.INF:
				off += site.at.distance_to(eye) * 0.00001
			if off < best_off:
				best_off = off
				best = [n, site]
	return best


## How far the middle of the hole of two ends is from the shaft of the
## pin or axle (from its collar out, or back along an axle from its tip);
## between two of another kind, how far apart they are.
static func _gap(a: JointSnap.End, b: JointSnap.End) -> float:
	var male: JointSnap.End = a if a.is_male() else b
	var other: JointSnap.End = b if male == a else a
	if not male.is_male() or other.is_male():
		return a.at.distance_to(b.at)
	var from: Vector3 = male.at - male.axis * male.back
	var to: Vector3 = male.at + male.axis * male.reach
	return other.at.distance_to(Geometry3D.get_closest_point_to_segment(other.at, from, to))


## Where the hole of [param mine] and [param site] meet: the one a person
## looks for while putting the part on.
static func _meeting(site: JointSnap.End, mine: JointSnap.End) -> Vector3:
	return site.at if mine.is_male() else mine.at


## The view turned to the side a joint opens to, the part's place framed, as
## a person turns to see the pin a part goes on.
## With [param meeting], from the other side where that has it the more in
## sight: a pin into the back of a beam with another in front of it.
func _look_at_joint(site: JointSnap.End, want: Transform3D, part: String,
		meeting: Vector3 = Vector3.INF) -> void:
	var box: AABB = (want * _library.mesh_for(part).bounds).abs()
	_camera.frame(box.merge(AABB(site.at, Vector3.ZERO)).grow(30.0), 1.3)
	var holder: BrickWorld.Brick = _world.get_brick(site.brick)
	var middle: Vector3 = (holder.transform * _library.mesh_for(holder.part_id).bounds).abs() \
		.get_center()
	var outward: Vector3 = site.axis if (site.middle() - middle).dot(site.axis) >= 0.0 \
		else -site.axis
	_camera.look_from((outward + Vector3(0.25, 0.7, 0.35)).normalized())
	await _frames(40)
	var hidden: float = _hidden_by(meeting) if meeting != Vector3.INF else 0.0
	if hidden <= 15.0:
		return
	_camera.look_from((-outward + Vector3(0.25, 0.7, 0.35)).normalized())
	await _frames(40)
	if _hidden_by(meeting) >= hidden:
		_camera.look_from((outward + Vector3(0.25, 0.7, 0.35)).normalized())
		await _frames(40)


## How far before [param point] the line from the eye meets a part down,
## in LDU: 0 when nothing stands between.
func _hidden_by(point: Vector3) -> float:
	var eye: Vector3 = _camera.global_position
	var hit: BrickLattice.Hit = _builder.lattice.raycast(eye, (point - eye).normalized())
	return maxf(0.0, eye.distance_to(point) - hit.distance) if hit.is_valid() else 0.0


## T, R and Shift-R, the fewest that bring the ghost to [param want], as a
## person presses them looking at it: each way tried from the hand as it was
## (put back between tries, uncounted), then the one found pressed, counted.
## How many; -1 when none of up to five does.
func _turn_onto(want: Transform3D, at: Vector2) -> int:
	if _exact_ghost(want):
		return 0
	var was: Dictionary = _builder.hand_state()
	for keys: Array in TURNS:
		_builder.set_hand_state(was)
		await _again(at)
		for code: String in keys:
			await _key(KEY_T if code == "t" else KEY_R, false, code == "R")
		await _again(at)
		if _exact_ghost(want):
			_builder.set_hand_state(was)
			await _again(at)
			for code: String in keys:
				_acts["key"] = int(_acts["key"]) + 1
				await _key(KEY_T if code == "t" else KEY_R, false, code == "R")
			await _again(at)
			return keys.size()
	_builder.set_hand_state(was)
	await _again(at)
	return -1


## The presses tried, fewest first: t is T, r is R, R is Shift-R.
const TURNS := [["t"], ["r"], ["R"], ["t", "r"], ["t", "R"], ["r", "r"], ["R", "R"],
	["t", "r", "r"], ["t", "R", "R"], ["r", "r", "r"], ["R", "R", "R"], ["r", "r", "r", "r"],
	["t", "r", "r", "r"], ["t", "R", "R", "R"], ["t", "r", "r", "r", "r"]]


## How far the hand drifts each way along a joint's line, in pixels.
const DRIFT := 12


## The pointer moved along [param site]'s line as the screen shows it, a
## pixel at a time, [constant DRIFT] each way from [param at], as a hand
## drifts: [how many places on the joint the ghost stood turned otherwise
## than at [param at], how many places it stood on the joint].
func _drift_along(site: JointSnap.End, at: Vector2) -> Array:
	var was: Basis = _builder.ghost_transform().basis
	var way: Vector2 = _screen(site.at + site.axis * 10.0) - _screen(site.at)
	way = way.normalized() if way.length() > 0.01 else Vector2.RIGHT
	var turned: int = 0
	var on: int = 0
	for k: int in range(-DRIFT, DRIFT + 1):
		await _move(at + way * k)
		if not _builder.is_on_joint():
			continue
		on += 1
		var now: Basis = _builder.ghost_transform().basis
		for n: int in 3:
			if (now[n] - was[n]).length() > EXACT_TURN:
				turned += 1
				break
	return [turned, on]


## The pointer nudged and back, so the ghost is worked out again where it is.
func _again(at: Vector2) -> void:
	await _move(at + Vector2(0, 1))
	await _move(at)


## Where a person points to put [param mine] on [param site]: a hole's middle
## for a pin or an axle in hand, and where the hole in hand goes, on the pin
## or along the axle, for a hole.
func _aim_for(site: JointSnap.End, mine: JointSnap.End) -> Vector2:
	if mine.is_male():
		var eye: Vector3 = _camera.global_position
		return _screen(site.aimed(eye, (site.at - eye).normalized()))
	return _screen(mine.at)


## Where Connect draws point [param n] on the screen while it offers them.
func _point_on_screen(n: int) -> Vector2:
	for point: Dictionary in _verbs.connect_tool.screen_points():
		if int(point["index"]) == n:
			return Vector2(point["x"], point["y"])
	return Vector2(-100, -100)


func _end_at(part: String, n: int, at: Transform3D) -> JointSnap.End:
	return (JointSnap.ends_for(_library, part)[n] as JointSnap.End).placed(at, 0)


## Of [param part]'s holes, along its length, the [param nth] from its first.
func _nth_hole(part: String, nth: int) -> int:
	var ends: Array = JointSnap.ends_for(_library, part)
	var holes: Array = []
	for n: int in ends.size():
		if (ends[n] as JointSnap.End).kind == "pin_hole":
			holes.append(n)
	holes.sort_custom(func(a: int, b: int) -> bool:
		return (ends[a] as JointSnap.End).at.x < (ends[b] as JointSnap.End).at.x)
	return holes[clampi(nth, 0, holes.size() - 1)]


## A hole of [param part] seven along from [param n].
func _other_hole(part: String, n: int) -> int:
	var ends: Array = JointSnap.ends_for(_library, part)
	var mine: Vector3 = (ends[n] as JointSnap.End).at
	var best: int = n
	for m: int in ends.size():
		var end: JointSnap.End = ends[m]
		if end.kind == "pin_hole" and absf(absf(end.at.x - mine.x) - 140.0) < 1.0:
			best = m
	return best


func _exact_ghost(want: Transform3D) -> bool:
	return _builder.has_preview() and _builder.can_place() \
		and _near(_builder.ghost_transform(), want)


static func _off_line(point: Vector3, site: JointSnap.End) -> float:
	var v: Vector3 = point - site.at
	return (v - site.axis * v.dot(site.axis)).length()


# -- helpers ----------------------------------------------------------------------


func _truth_of(file: String) -> Array:
	_main.call("clear_model")
	await _frames(4)
	_store.open_text(FileAccess.get_file_as_string(SETS + file), file.get_basename())
	await _frames(10)
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append([brick.part_id, brick.color_code, brick.transform])
	return out


## Taken into hand as from a tile of the bin, in its colour: one click.
func _hold(part: String, colour: int) -> void:
	_main.call("_on_part_chosen", part)
	for _n: int in 600:
		if _library.mesh_for(part) != null:
			break
		await process_frame
	_builder.held_color = colour
	_acts["click"] = int(_acts["click"]) + 1
	await _frames(3)


## The part put down last: the newest id.
func _newest() -> BrickWorld.Brick:
	var best: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if best == null or brick.id > best.id:
			best = brick
	return best


static func _near(a: Transform3D, b: Transform3D) -> bool:
	if a.origin.distance_to(b.origin) > EXACT_PLACE:
		return false
	for n: int in 3:
		if (a.basis[n] - b.basis[n]).length() > EXACT_TURN:
			return false
	return true


func _ldr_of(at: Transform3D) -> String:
	var numbers: PackedFloat64Array = LdrModel.from_transform(at)
	var words: PackedStringArray = []
	for n: int in numbers.size():
		words.append(String.num(numbers[n], 3 if n < 3 else 4))
	return " ".join(words)


func _count_from() -> void:
	_acts = {"point": 0, "click": 0, "key": 0}


func _total() -> int:
	return int(_acts["point"]) + int(_acts["click"]) + int(_acts["key"])


func _count() -> int:
	return _world.brick_count() - _store.scenery.size()


func _screen(point: Vector3) -> Vector2:
	return _camera.unproject_position(point)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	Input.parse_input_event(event)
	await _frames(3)


func _act_move(at: Vector2) -> void:
	_acts["point"] = int(_acts["point"]) + 1
	await _move(at)


func _button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = _as_event(at)
	event.global_position = event.position
	Input.parse_input_event(event)


func _click(at: Vector2) -> void:
	await _move(at)
	_button(at, true)
	await _frames(2)
	_button(at, false)
	await _frames(4)


## A click somewhere new: one action, as the walk counts one.
func _act_click(at: Vector2) -> void:
	_acts["click"] = int(_acts["click"]) + 1
	await _click(at)


func _key(code: Key, command: bool = false, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		event.shift_pressed = shift
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)


func _act_key(code: Key) -> void:
	_acts["key"] = int(_acts["key"]) + 1
	await _key(code)


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var size: Vector2i = DisplayServer.window_get_size()
	var path: String = ProjectSettings.globalize_path("res://shots/connect/%dx%d/%s.png" % [
		size.x, size.y, name])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
	print("    picture: %s" % path)
