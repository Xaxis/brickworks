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

	print("\n%d of %d checks pass" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)
