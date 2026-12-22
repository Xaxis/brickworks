## Where the time goes when a phone's or a tablet's Parts opens in Full
## (padfix, 2026-12-22): devicewalk counted parts_open "slow" on an iPhone SE
## (104 ms of script before its answer drew) and an iPad side by side (159 ms)
## every night since 12-17. A measure, not a check.
##
##   godot --headless --path . --script src/dev/partsopen_probe.gd -- [--tablet]
##   tools/probe.sh partsopen_probe [--tablet]
##   yes c | godot --headless -d --profiling --path . --script src/dev/partsopen_probe.gd -- --catch
##
## The studio laid out as a browser's touch layout (Phone._on), Full, then
## Parts opened by the bar's own path (PhoneShell._chose("parts")) split in
## its steps: the parts browser made (Main.parts_dock), mounted in the sheet
## (_mount_browser), the sheet opened (_toggle), then the next three frames
## (headless draws nothing: the rest of each frame, its deferred calls and
## layout, to the next process_frame) and the nodes made in each. Then closed
## and opened again: the second open, for the frames' floor.
## Prints "partsopen: <step> <ms>" lines; exits 0.
##
## 12-22, native headless: the browser is made and mounted at start on both;
## the first open's three frames 28.7, 19.1 and 12.9 ms on a phone (no node
## made) against 6.6, 6.1 and 7.2 for the second, and 25.5 ms with 39 cells
## made on a tablet against 6.2. Its script share is about 10 ms (the grid's
## relayout and 23 cells bound, their sketches drawn, the sheet opened); the
## rest is the engine laying out and shaping the browser the first time it is
## shown at the sheet's size. devicewalk's web builds: 97-104 ms (SE) and
## 159-196 ms (iPad).
extends SceneTree

var _main: Node
var _phone: Node


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _ms(from: int) -> float:
	return snappedf((Time.get_ticks_usec() - from) / 1000.0, 0.1)


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(600.0).timeout.connect(func() -> void:
		print("partsopen probe: not finished in time")
		quit(1))
	var tablet: bool = OS.get_cmdline_user_args().has("--tablet")
	Phone._on = 1
	Phone._wide = tablet
	ShellPrefs.put("controls", "full")
	root.size = Vector2i(1180, 820) if tablet else Vector2i(375, 667)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(60)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_phone = _main.get("_phone")
	if _phone == null:
		print("partsopen probe: no phone layout")
		quit(1)
		return
	print("partsopen: %s, room %s, browser made before %s" % ["tablet" if tablet else "phone",
		str(root.get_visible_rect().size), str(_main.get("_parts_dock") != null)])
	for round: int in 2:
		var parts: Node = _phone.get("_parts")
		var start: int = Time.get_ticks_usec()
		var at: int = start
		_main.call("parts_dock")
		print("partsopen: %d made %s" % [round, _ms(at)])
		at = Time.get_ticks_usec()
		if not (parts as Node).is_ancestor_of(_phone.get("browser")):
			_phone.call("_mount_browser")
		print("partsopen: %d mounted %s" % [round, _ms(at)])
		at = Time.get_ticks_usec()
		_phone.call("_toggle", parts, "half")
		print("partsopen: %d opened %s" % [round, _ms(at)])
		# --catch: the frame of the first open held past a second, so that
		# `godot -d --profiling` prints it, its functions by time.
		if round == 0 and OS.get_cmdline_user_args().has("--catch"):
			OS.delay_msec(1100)
		var call_ms: float = _ms(start)
		# Headless draws nothing (frame_pre_draw never comes): the rest of the
		# frame (deferred calls, layout, the canvas) to the next frame's
		# process, then that frame and the one after, nodes made in each.
		var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var laps: Array = []
		for _n: int in 3:
			at = Time.get_ticks_usec()
			await process_frame
			var now_nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			laps.append("%s ms +%d nodes" % [_ms(at), now_nodes - nodes])
			nodes = now_nodes
		print("partsopen: %d call %s, then frames %s, all %s" % [round, call_ms, ", ".join(laps),
			_ms(start)])
		await _frames(30)
		(parts as Node).call("close")
		await _frames(30)
	print("partsopen probe: measured")
	quit(0)
