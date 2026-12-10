## turnframe: a phone turned on its side and back draws the turn in one frame
## of under a second, the frames after it under 100 ms, and looks the same
## after as before (turnframe, 12-10).
##
##   godot --path . --resolution 1170x2532 --script src/dev/turnframe_probe.gd
##   tools/probe.sh turnframe_probe [-- --pictures=DIR] [--bar] [--whence]
##   --pictures=DIR  each picture kept as a PNG there (else in user://)
##   --bar           the times are checks (a turn's frame under TURN_MS, the
##                   NEXT frames after it under NEXT_MS), not only measures
##   --whence        where the theme changes in a turn's frame came from
##
## A browser's phone at 3 device pixels a point, 390 x 844 points (Main
## .scaled_as_web), the sign-in screen made as a deployment with accounts
## makes it (reds11's phone_signin_settle_probe), and turned as a person
## turns it: on its side (844 x 390, 1.85 to 1.23 units a point) and upright
## again, twice, with the sign-in screen put away; then in light; then with
## the Parts sheet up, and More; then with the sign-in screen up for Share.
## Each turn's frame is timed from the turn to the next frame, and the NEXT
## frames after it, with what the app's laps (FrameLaps) say each piece took
## and how many theme changes the controls heard in it. reds11 measured the
## turn's frame at 5.3-5.8 s (pre261: 24.6-26.9 s); this probe at 4.2-6.9 s
## on reds11's b4464e47b, and 0.25-0.40 s after turnframe.
##
## Pictures, compared pixel by pixel (Image.compute_image_metrics): each
## orientation before a turn and after turning away and back, in dark with
## the screen away, in light, with a sheet up, and with the sign-in screen
## up. A first pair taken with no turn between gives what moves by itself
## (none, measured). Kept with --pictures=DIR, a run's are compared with
## another's by bench/results/turnframe-2026-12-10/compare_pictures.py.
## It exits 1 on any FAIL.
extends SceneTree

const RATIO := 3.0
const PHONE := Vector2i(390, 844)
## The bar (--bar): the turn's frame and each of the frames after it.
const TURN_MS := 1000.0
const NEXT_MS := 100.0
const NEXT := 10
## Frames let pass after a turn before a picture: the turn's own deferred
## sizing and placing done.
const SETTLE := 40
## TouchSizing.SIZE_OWED by name: the probe runs on the commits before it too
## (turnframe's table).
const OWED := &"touch_size_owed"

var _failures: int = 0
var _bar: bool = false
var _whence: bool = false
var _pictures: String = ""
var _main: Node
var _gate: Control
## Theme changes heard by every control this frame, and where from (--whence).
var _heard: int = 0
var _from: Dictionary = {}
## The turns' rows for the table at the end: [name, turn ms, most of the
## next ms, theme changes, laps].
var _rows: Array = []
## Pictures by name: Image.
var _shots: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _check(ok: bool, what: String) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_bar = args.has("--bar")
	_whence = args.has("--whence")
	for arg: String in args:
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	if _pictures.is_empty():
		_pictures = OS.get_user_data_dir().path_join("turnframe")
	DirAccess.make_dir_recursive_absolute(_pictures)
	if DisplayServer.get_name() == "headless":
		print("turnframe_probe: needs a window (Room.across is 0 headless)")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://turnframe_session.json"
	Account._clear()
	ShellPrefs.put("interface_size", 1.0)
	(load("res://src/main.gd") as GDScript).set("scaled_as_web", true)
	(load("res://src/ui/app_header.gd") as GDScript).set("web_layout", true)
	Room.device_ratio = RATIO
	Phone._on = 1
	Phone._wide = false
	Input.emulate_touch_from_mouse = true
	FrameLaps.on = true
	root.size = Vector2i(roundi(PHONE.x * RATIO), roundi(PHONE.y * RATIO))
	await _frames(3)
	node_added.connect(_added)
	_main = load("res://src/main.tscn").instantiate()
	_main.set("gate_for_probe", true)
	root.add_child(_main)
	for _n: int in 3600:
		await process_frame
		if bool(_main.get("_built")):
			break
	if not _check(bool(_main.get("_built")) and _main.get("_phone") != null, "the app up, laid out for a phone"):
		_finish()
		return
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	_gate = _main.get("_gate")
	if not _check(_gate != null and not _gate.visible, "the sign-in screen made and put away"):
		_finish()
		return
	await _frames(SETTLE)
	var counts: Array = _tree_counts()
	print("turnframe_probe: %s points at %sx, %.2f units a point; %d controls, %d of them shown (load %s)" % [
		PHONE, str(RATIO), Phone.per_point(root), counts[0], counts[1], _load()])
	var upright: Vector2i = root.size
	var side := Vector2i(upright.y, upright.x)

	print("\n1. still: two pictures with no turn between (what moves by itself)")
	await _shot("still_a")
	await _frames(SETTLE)
	await _shot("still_b")
	_same("still_a", "still_b", "nothing moves by itself, upright, dark")

	print("\n2. dark, the sign-in screen away: on its side and upright, twice")
	await _shot("up_dark")
	await _turn(side, "side_1")
	await _shot("side_dark")
	await _turn(upright, "upright_1")
	await _shot("up_dark_again")
	await _turn(side, "side_2")
	await _shot("side_dark_again")
	await _turn(upright, "upright_2")
	_same("up_dark", "up_dark_again", "upright, dark: the same after a turn on its side and back")
	_same("side_dark", "side_dark_again", "on its side, dark: the same after a turn upright and back")

	print("\n3. light, the sign-in screen away: on its side and upright")
	BwTheme.set_dark(self, false)
	await _frames(SETTLE)
	await _shot("up_light")
	await _turn(side, "side_light")
	await _shot("side_light")
	await _turn(upright, "upright_light")
	await _shot("up_light_again")
	await _turn(side, "side_light_2")
	await _shot("side_light_again")
	await _turn(upright, "upright_light_2")
	_same("up_light", "up_light_again", "upright, light: the same after a turn")
	_same("side_light", "side_light_again", "on its side, light: the same after a turn")
	BwTheme.set_dark(self, true)
	await _frames(SETTLE)

	print("\n4. dark, a sheet up as the phone turns: Parts, then More")
	var phone: Node = _main.get("_phone")
	for sheet: Array in [["parts", "Parts"], ["more", "More"]]:
		phone.call("_chose", sheet[0])
		await _frames(SETTLE)
		var open: Variant = phone.get("_" + str(sheet[0]))
		_check(open is Control and bool((open as Object).call("is_open")), "%s is up" % sheet[1])
		await _shot("up_" + str(sheet[0]))
		await _turn(side, "side_" + str(sheet[0]))
		await _shot("side_" + str(sheet[0]))
		_check(bool((phone.get("_" + str(sheet[0])) as Object).call("is_open")), "%s is still up on its side" % sheet[1])
		await _turn(upright, "upright_" + str(sheet[0]))
		await _shot("up_" + str(sheet[0]) + "_again")
		_same("up_" + str(sheet[0]), "up_" + str(sheet[0]) + "_again", "upright, %s up: the same after a turn" % sheet[1])
		phone.call("_chose", sheet[0])
		await _frames(SETTLE)

	print("\n5. a panel put away at a turn is sized for a finger as it is next shown")
	await _owed_panels()

	print("\n6. dark, the sign-in screen up for Share: on its side and upright")
	_gate.call("ask", "share", "")
	await _frames(SETTLE)
	_check(_gate.visible, "the sign-in screen is up")
	await _shot("up_door")
	await _turn(side, "side_door")
	await _shot("side_door")
	await _turn(upright, "upright_door")
	await _shot("up_door_again")
	await _turn(side, "side_door_2")
	await _shot("side_door_again")
	await _turn(upright, "upright_door_2")
	_same("up_door", "up_door_again", "upright, the sign-in screen up: the same after a turn")
	_same("side_door", "side_door_again", "on its side, the sign-in screen up: the same after a turn")

	print("\nturn                 frame ms   most after   theme changes   laps (ms)")
	for row: Array in _rows:
		print("TURN %-16s %8.0f %12.0f %15d   %s" % [row[0], row[1], row[2], row[3], row[4]])
	print("(load at the end %s)" % _load())
	_finish()


## [param to] as the window's size, as a phone turned; the turn's frame and
## the NEXT after it timed, with their laps and theme changes.
func _turn(to: Vector2i, label: String) -> void:
	await _frames(2)
	FrameLaps.take()
	_heard = 0
	_from = {}
	var began: int = Time.get_ticks_usec()
	root.size = to
	await process_frame
	var turn_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	var laps: Dictionary = FrameLaps.take()
	var heard: int = _heard
	var from: Dictionary = _from
	var most: float = 0.0
	var times := PackedStringArray()
	for _n: int in NEXT:
		var at: int = Time.get_ticks_usec()
		await process_frame
		var ms: float = (Time.get_ticks_usec() - at) / 1000.0
		most = maxf(most, ms)
		times.append("%.0f" % ms)
	FrameLaps.take()
	var shown := PackedStringArray()
	var names: Array = laps.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return float(laps[a]) > float(laps[b]))
	for name: String in names:
		shown.append("%s %.0f" % [name, float(laps[name])])
	_rows.append([label, turn_ms, most, heard, ", ".join(shown)])
	print("  %s: the turn's frame %.0f ms (%d theme changes heard), the %d after: %s ms; laps: %s" % [
		label, turn_ms, heard, NEXT, " ".join(times), ", ".join(shown)])
	if _whence:
		var keys: Array = from.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return int(from[a]) > int(from[b]))
		for key: String in keys.slice(0, 8):
			print("      %d from %s" % [int(from[key]), key])
	if _bar:
		_check(turn_ms < TURN_MS, "%s: the turn's frame %.0f ms, under %.0f" % [label, turn_ms, TURN_MS])
		_check(most < NEXT_MS, "%s: each of the %d frames after it under %.0f ms (most %.0f)" % [label, NEXT, NEXT_MS,
			most])
	await _frames(SETTLE)


## TouchSizing sizes the panels laid out for a finger that are shown when the
## points to the unit change, and each other one as it is next shown: after
## the turns, none shown is still owed its sizing, and the model tree's
## drawer, opened, is sized at the points of the moment (sized again, nothing
## in it changes) with nothing owed.
func _owed_panels() -> void:
	var owed_shown: int = 0
	var owed_hidden: int = 0
	for panel: Node in get_nodes_in_group(TouchSizing.SIZED):
		if panel is Control and panel.has_meta(OWED):
			if (panel as Control).is_visible_in_tree():
				owed_shown += 1
			else:
				owed_hidden += 1
	_check(owed_shown == 0, "after the turns, no panel shown is still owed its sizing (%d put away are)" % owed_hidden)
	var dock: SideDock = _main.get("_bin_dock")
	var stack: Control = _main.get("_stack")
	if dock == null or stack == null:
		_check(false, "the model tree's drawer and its panels are there")
		return
	dock.set_open(true, false)
	await _frames(SETTLE)
	var sizes: Array = _sizes(stack)
	var touch: TouchSizing = get_first_node_in_group(TouchSizing.SELF)
	touch.size_tree(stack)
	await _frames(2)
	var again: Array = _sizes(stack)
	var moved: int = 0
	for n: int in mini(sizes.size(), again.size()):
		if sizes[n] != again[n]:
			moved += 1
	_check(stack.is_visible_in_tree() and not stack.has_meta(OWED) and moved == 0 \
			and sizes.size() == again.size(),
		"the model tree's drawer opened after the turns: shown, owing nothing, and sized again %d of its %d controls change"
		% [moved, sizes.size()])
	dock.set_open(false, false)
	await _frames(SETTLE)


## Each control under [param root]: its words' size and its least size.
func _sizes(root: Node) -> Array:
	var out: Array = []
	var walk: Array[Node] = [root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		for n: int in node.get_child_count(true):
			walk.append(node.get_child(n, true))
		if node is Control:
			out.append([(node as Control).get_theme_font_size(&"font_size"), (node as Control).custom_minimum_size])
	return out


## Each control heard once, however often it enters the tree (a turn moves
## the tools' column and the parts browser).
func _added(node: Node) -> void:
	if node is Control and not node.has_meta(&"turnframe_heard"):
		node.set_meta(&"turnframe_heard", true)
		(node as Control).theme_changed.connect(_theme_heard.bind(node))


## One control's theme change heard; with --whence, one in 25 traced to the
## script that made it, or, told by the engine's deferred calls, to the theme
## the control is under (its nearest holder's) and whether it is shown.
func _theme_heard(control: Control) -> void:
	_heard += 1
	if not _whence or _heard % 25 != 1:
		return
	var calls := PackedStringArray()
	for frame: Dictionary in get_stack():
		if str(frame.get("source", "")) == (get_script() as Script).resource_path:
			continue
		calls.append("%s.%s" % [str(frame.get("source", "")).get_file().get_basename(), str(frame.get("function", ""))])
		if calls.size() >= 3:
			break
	var said: String = " < ".join(calls) if not calls.is_empty() else "the engine's deferred calls, under %s, %s" % [
		_holder_of(control), "shown" if control.is_visible_in_tree() else "hidden"]
	_from[said] = int(_from.get(said, 0)) + 25


## The theme [param control] is drawn in: its nearest holder's, by its file
## or its holder's name, or the default.
func _holder_of(control: Control) -> String:
	var up: Node = control
	while up != null:
		var theme: Theme = up.get("theme") as Theme if (up is Control or up is Window) else null
		if theme != null:
			return theme.resource_path.get_file() if not theme.resource_path.is_empty() else "a theme of %s's" % up.name
		up = up.get_parent()
	return "the default theme"


## [every control in the tree, those shown].
func _tree_counts() -> Array:
	var all: int = 0
	var shown: int = 0
	var walk: Array[Node] = [root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		for n: int in node.get_child_count(true):
			walk.append(node.get_child(n, true))
		if node is Control:
			all += 1
			if (node as Control).is_visible_in_tree():
				shown += 1
	return [all, shown]


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	_shots[name] = image
	image.save_png(_pictures.path_join(name + ".png"))


## Whether pictures [param a] and [param b] are the same, pixel for pixel.
func _same(a: String, b: String, what: String) -> void:
	var one: Image = _shots.get(a)
	var two: Image = _shots.get(b)
	if one == null or two == null or one.get_size() != two.get_size():
		_check(false, "%s: %s and %s not both taken at one size" % [what, a, b])
		return
	var metrics: Dictionary = one.compute_image_metrics(two, false)
	var most: float = float(metrics.get("max", 0.0))
	_check(most == 0.0, "%s (%s vs %s: most %.0f, mean %.4f of 255)" % [what, a, b, most,
		float(metrics.get("mean", 0.0))])


func _load() -> String:
	var file := FileAccess.open("/proc/loadavg", FileAccess.READ)
	return " ".join(file.get_line().split(" ").slice(0, 3)) if file != null else "?"


func _finish() -> void:
	ShellPrefs.put("interface_size", 1.0)
	print("")
	print("turnframe_probe: %s" % ("all passed" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
