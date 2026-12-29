## Whether the design system's motion plays: BwTheme.reduce_motion, from
## each answer it reads.
##
##   godot --headless --path . --script src/dev/reduce_motion_probe.gd
##
## The engine says 1 when the OS asks for less motion, 0 when it does not,
## and -1 where it cannot say, as the web and Linux answer. Typed bool, -1
## read as yes, so no dialog, sheet, toast or ring moved in a browser or on
## Linux, and the first build's turn at Save never played there (motionfix,
## 12-26). The person's Settings, Reduce motion, did not reach the design
## system at all. Here, every answer the engine, a browser and a check's
## override can give, Settings on and off, gives the right one, and the app's
## own reduce_motion and duration follow Settings as a person ticks it.
## Run in a window (`godot --path . --resolution 1280x800 --script ...`), the
## engine's own answer there is -1 on Linux and the motion plays.
##
## (c) Ten of the app's own motions read Settings alone after motionfix
## (#466): an OS asking for less still had the camera glide, the first
## house's turn, the build go up, the frame's columns slide, the code boxes
## shake, Simple's parts drop onto their studs, a phone buzz and a link's
## motion play over and over. Each is asked here with the OS asking for less
## (a check's override 1, in the system's place as the engine's 1 is) and
## Settings unset: still; and with motion allowed (override 0): as it was
## (uifit1229). Main's link played once and kept, end to end, is
## playlink_probe's case 6.
extends SceneTree

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	var engine: int = DisplayServer.accessibility_should_reduce_animation()
	var headless: bool = DisplayServer.get_name() == "headless"
	print("reduce_motion_probe: the engine's answer here %d, on %s" % [engine, DisplayServer.get_name()])
	ShellPrefs.put("reduce_motion", false)
	BwTheme.reduce_override = -1

	print("\n(a) the answers, one at a time (BwTheme.keeps_still)")
	# Asked by name, so the probe runs (and fails) on a tree without them.
	var theme_script: GDScript = load("res://ui/theme/bw_theme.gd")
	var by_answers: bool = theme_script.get_script_method_list() \
		.any(func(m: Dictionary) -> bool: return str(m.name) == "keeps_still")
	_check(by_answers, "BwTheme decides from the engine's answer, the browser's, a check's and Settings' as told")
	if by_answers:
		# [Settings, override, engine, browser, no screen, kept still?, why]
		var cases: Array = [
			[false, -1, -1, -1, false, false, "the engine can't say (-1), no browser: motion plays"],
			[false, -1, 0, -1, false, false, "the OS says not to reduce (0): motion plays"],
			[false, -1, 1, -1, false, true, "the OS asks for less (1): still"],
			[true, -1, -1, -1, false, true, "Settings on, the engine can't say: still"],
			[true, -1, 0, -1, false, true, "Settings on, the OS says not to reduce: still (Settings wins)"],
			[true, -1, 1, -1, false, true, "Settings on, the OS asks for less: still"],
			[false, -1, -1, 0, false, false, "a browser that doesn't ask (prefers-reduced-motion no): motion plays"],
			[false, -1, -1, 1, false, true, "a browser that asks (prefers-reduced-motion: reduce): still"],
			[true, -1, -1, 0, false, true, "Settings on in a browser that doesn't ask: still"],
			[false, 0, 1, 1, false, false, "a check's override 0 in the system's place: motion plays"],
			[true, 0, -1, -1, false, true, "Settings on over a check's override 0: still (Settings wins)"],
			[false, 1, 0, 0, false, true, "a check's override 1: still"],
			[false, -1, -1, -1, true, true, "no screen (headless), no override: still"],
			[false, 0, -1, -1, true, false, "no screen, a check timing motion (override 0): motion plays"],
		]
		for one: Array in cases:
			var still: bool = bool(theme_script.call("keeps_still", one[0], one[1], one[2], one[3], one[4]))
			_check(still == bool(one[5]), "Settings %s, override %d, engine %d, browser %d%s: %s (%s)" % [
				"on" if one[0] else "off", one[1], one[2], one[3], ", no screen" if one[4] else "",
				one[6], "still" if still else "moving"])

	print("\n(b) the app's own answer here, the engine's %d, Settings ticked as a person ticks it" % engine)
	var open: float = float(BwTokens.MOTION["open"])
	BwTheme.reduce_override = 0
	ShellPrefs.put("reduce_motion", false)
	_check(not BwTheme.reduce_motion() and is_equal_approx(BwTheme.duration("open"), open),
		"a check holding motion on, Settings off: a dialog opens over %.2f s (%.2f)" % [open, BwTheme.duration("open")])
	ShellPrefs.put("reduce_motion", true)
	_check(BwTheme.reduce_motion() and BwTheme.duration("open") == 0.0,
		"Settings, Reduce motion on: the design system keeps still too, the dialog there at once (%.2f s)"
		% BwTheme.duration("open"))
	ShellPrefs.put("reduce_motion", false)
	BwTheme.reduce_override = -1
	if headless:
		_check(BwTheme.reduce_motion(), "headless, nothing drawn: nothing moves")
	elif engine != 1:
		_check(not BwTheme.reduce_motion() and is_equal_approx(BwTheme.duration("open"), open),
			"a window whose engine says %d, Settings off: motion plays (a dialog over %.2f s)"
			% [engine, BwTheme.duration("open")])
		ShellPrefs.put("reduce_motion", true)
		_check(BwTheme.reduce_motion(), "the same window, Settings on: still")
		ShellPrefs.put("reduce_motion", false)
	else:
		_check(BwTheme.reduce_motion(), "a window whose OS asks for less (1): still")
	# The page's answer outside a browser: none.
	_check(OS.has_feature("web") or int(theme_script.call("page_reduces")) == -1 if by_answers else false,
		"outside a browser the page's answer is none (-1)")

	await _callers()
	BwTheme.reduce_override = -1
	print("\n%d of %d checks pass" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


## (c) Each motion that read Settings alone, with the OS asking for less and
## Settings unset (override 1), then with motion allowed (override 0).
func _callers() -> void:
	print("\n(c) the app's own motions, the OS asking for less and Settings unset, then motion allowed")
	ShellPrefs.put("reduce_motion", false)
	ShellPrefs.put("haptics", "")
	var library := PartLibrary.new()
	if not library.load_catalogue():
		_check(false, "the catalogue loads (tools/fetch_data.sh)")
		return
	var world := BrickWorld.new()
	world.library = library
	root.add_child(world)
	var playback := BuildPlayback.new()
	playback.world = world
	playback.library = library
	root.add_child(playback)
	var camera := CadCamera.new()
	root.add_child(camera)
	var dock := SideDock.new()
	dock.setup(Control.new(), SideDock.Edge.RIGHT, 300.0)
	root.add_child(dock)
	dock.fix_in_place()
	var boxes := CodeBoxes.new()
	root.add_child(boxes)
	await process_frame
	# A stack of twenty, a course each: steps to go up in (playback_probe's).
	var ids := PackedInt64Array()
	for n: int in 20:
		ids.append(world.add_brick("3001", 4, Transform3D(Basis.IDENTITY, Vector3(0.0, 24.0 * n, 0.0))))
	world._flush()
	# Main and Simple's layer as the app has them, by the parts they read:
	# the model's world and its documents (DocumentManager.active_doc).
	var main: Node = (load("res://src/main.gd") as GDScript).new()
	var docs := DocumentManager.new()
	root.add_child(docs)
	docs.show_view(docs.add(ModelDocument.new(world, null)))
	main.set("_docs", docs)
	main.set("_world", world)
	var layer := SimpleLayer.new()
	layer.app = main
	world.motions = Motions.new()
	var lift := Motions.Motion.new()
	lift.name = "lift"
	lift.seconds = 1.0
	world.motions.put(lift)
	main.set("_motion_link", "lift")

	for override: int in [1, 0]:
		BwTheme.reduce_override = override
		var less: bool = override == 1
		var asked: String = "the OS asks for less, Settings unset" if less else "motion allowed"

		# The camera's glide (CadCamera._process): sent round to the back,
		# there at once, or a sixtieth of a second's way along.
		camera.set_view("front")
		camera.call("_apply", 1.0)
		camera.set_view("back")
		camera.call("_process", 1.0 / 60.0)
		var left: float = absf(angle_difference(float(camera.get("_yaw")), float(camera.get("_target_yaw"))))
		_check((left < 0.001) == less, "%s: the camera sent round is %s (%.3f rad to go)" % [
			asked, "there at once" if less else "gliding there", left])
		camera.call("_apply", 1.0)

		# The first house's turn round (CadCamera.turn_round).
		camera.turn_round(2.0)
		var share: float = camera.round_share()
		_check((share < 0.0) == less, "%s: the view's turn round %s (%.2f)" % [
			asked, "never begins" if less else "begins", share])
		camera.set("_round_at", -1)

		# The build going up (BuildPlayback.play, play_new).
		var played: bool = playback.play({})
		playback.stop()
		_check(played != less, "%s: the model %s (play: %s)" % [
			asked, "simply there" if less else "goes up", played])
		played = playback.play_new(ids)
		playback.stop()
		_check(played != less, "%s: the parts just put down %s (play_new: %s)" % [
			asked, "simply there" if less else "go up", played])

		# The frame's column folding (SideDock.set_open, fixed in place).
		dock.set_open(false)
		var tween: Tween = dock.get("_tween")
		var sliding: bool = tween != null and tween.is_valid() and tween.is_running()
		var holder: Control = dock.get("_holder")
		_check(sliding != less and (not less or holder.custom_minimum_size.x == 0.0),
			"%s: the frame's column folds %s (%.0f wide)" % [
				asked, "at once" if less else "sliding", holder.custom_minimum_size.x])
		dock.set_open(true, false)

		# The code boxes' shake at a refused code (CodeBoxes.shake).
		boxes.shake()
		var shaking: Tween = boxes.get("_shaking")
		var shook: bool = shaking != null and shaking.is_valid() and shaking.is_running()
		_check(shook != less, "%s: a refused code's boxes %s" % [asked, "keep still" if less else "shake"])
		if shook:
			shaking.kill()
		boxes.shake_offset = 0.0

		# Simple's parts dropping the last LDU onto their studs (SimpleLayer._seat).
		layer.call("_seat", [ids[0]])
		var seating: bool = not (layer.get("_seating") as Dictionary).is_empty()
		_check(seating != less, "%s: a part put down in Simple %s" % [
			asked, "is on its studs at once" if less else "drops onto its studs"])
		(layer.get("_seating") as Dictionary).clear()
		world.set_drawn({})

		# A phone's buzz as you build, Touch unchosen (FeelAudio.touch).
		_check(FeelAudio.touch() != less, "%s: Buzz as you build, unchosen, is %s" % [
			asked, "off" if less else "on"])

		# A link's motion: drawn only, over and over, or once, kept (Main).
		var over: bool = bool(main.call("_link_draws_only"))
		_check(over != less, "%s: a link's motion plays %s" % [
			asked, "once, kept" if less else "over and over, drawn only"])

	world.motions = null
	layer.free()
	main.free()
