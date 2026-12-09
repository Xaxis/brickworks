## Simulate opened on the showcase orrery, timed as a person meets it: from
## the press to the readout naming Mars's turns, every frame in between and
## on until where it stops is said.
##
##   godot --headless --path . --script src/dev/simopen_probe.gd
##
## simopen (2026-12-07): in the web build, opening Simulate on the orrery
## (502 parts) held one frame 15.6 s and the readout came 21.1 s after
## Alt+U (sweepfast's FINDINGS). The orrery's mechanism was read on the
## frame (Simulation.read, a big model's only from 600 parts on a worker),
## then the joints a drag reads (Bodies, unless the drag had them read) and
## its balance weighed over the cycle on the frame too.
extends SceneTree

## Seconds from the press to the readout, at most.
const BAR_S := 1.0
## The longest frame from the press until the stops are said, ms.
const FRAME_MS := 50.0

var _failures: int = 0
var _main: Node
var _frames_at: Array = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _tick() -> void:
	_frames_at.append(Time.get_ticks_usec())


func _run() -> void:
	await process_frame
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://simopen_probe_session.json"
	Account._clear()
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
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	var store: ModelStore = _main.get("_store")
	store.keeps = false
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", ProjectSettings.globalize_path("res://models/orrery.ldr"))
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 300000:
		await process_frame
		if store.awaited.is_empty() and world.brick_count() > 0:
			break
	await _frames(5)
	playback = _main.get("_playback")
	if playback is BuildPlayback and (playback as BuildPlayback).is_playing():
		(playback as BuildPlayback).stop()
	builder.forget_history()
	builder.clear_selection()
	# As the page waits for it (sweepfast_flow): the model open and still, the
	# drag's joints read ahead once it stood still.
	var grab: GrabDrag = _main.get("_grab_drag")
	began = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 120000:
		await process_frame
		if grab == null or (grab.is_ready() and not grab.is_reading()):
			break
	await _frames(30)
	# And Simulate's mechanism read ahead for it (Main._read_simulate_ahead),
	# where the build does that: waited for, as the page waits for its
	# state's simulate_ahead.
	var ahead_ms: int = -1
	if _reads_ahead():
		began = Time.get_ticks_msec()
		while Time.get_ticks_msec() - began < 120000:
			await process_frame
			if Later.loaded(&"SimulatePanel") and bool(Later.script(&"SimulatePanel").call(
					"is_read_ahead", world, store.scenery)):
				ahead_ms = Time.get_ticks_msec() - began
				break
	print("simopen_probe: the orrery, %d parts; the drag's joints %s; Simulate's mechanism %s" % [
		world.brick_count(), "read" if grab != null and grab.is_ready() else "not read",
		"read ahead %d ms after them" % ahead_ms if ahead_ms >= 0 else "not read ahead"])

	process_frame.connect(_tick)
	var loaded_before: Dictionary = Later.took.duplicate()
	var pressed: int = Time.get_ticks_usec()
	_main.call("open_simulate")
	print("  the press's own frame, to the panel's first wait: %.1f ms" % ((Time.get_ticks_usec() - pressed) / 1000.0))
	var panel: Node = _main.get("_simulate_made")
	var read_at: int = 0
	var done_at: int = 0
	while Time.get_ticks_usec() - pressed < 600 * 1000000:
		await process_frame
		if panel == null:
			panel = _main.get("_simulate_made")
			continue
		var readout: String = str(panel.call("said").get("readout", ""))
		if read_at == 0 and readout.contains("Mars"):
			read_at = Time.get_ticks_usec()
		var sim: Simulation = panel.get("sim")
		if read_at > 0 and sim != null and sim.stops_done and not bool(panel.get("_driving")) \
				and not Working.is_busy():
			done_at = Time.get_ticks_usec()
			break
	process_frame.disconnect(_tick)
	var to_read: Array = _gaps(pressed, read_at)
	var to_done: Array = _gaps(pressed, done_at)
	print("  pressed to the readout: %.3f s, %d frames, the longest %.1f ms" % [
		(read_at - pressed) / 1e6, to_read.size(), _most(to_read)])
	print("  pressed to the stops said: %.3f s, %d frames, the longest %.1f ms, over 16 ms: %d, over 50 ms: %d" % [
		(done_at - pressed) / 1e6, to_done.size(), _most(to_done), _over(to_done, 16.0), _over(to_done, 50.0)])
	if panel != null and panel.get("took") != null:
		print("  where it went: %s" % JSON.stringify(panel.get("took")))
	var loaded: Dictionary = {}
	for name: StringName in Later.took:
		if not loaded_before.has(name):
			loaded[name] = Later.took[name]
	print("  scripts loaded by the press, ms: %s" % JSON.stringify(loaded))
	if panel != null:
		print("  stops: %s" % (panel.get("_stops") as Label).text.replace("\n", " | "))
	_check("the readout in under %.1f s (%.3f s)" % [BAR_S, (read_at - pressed) / 1e6],
		read_at > 0 and (read_at - pressed) / 1e6 < BAR_S)
	_check("no frame over %.0f ms until the stops are said (%.1f ms)" % [FRAME_MS, _most(to_done)],
		done_at > 0 and _most(to_done) <= FRAME_MS)
	print("\nsimopen_probe: %s (%d failed)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)


## Whether this build reads Simulate's mechanism ahead (the base of the
## change does not: run on it, the probe times the press as it was).
func _reads_ahead() -> bool:
	return _main.has_method("_read_simulate_ahead")


## The gaps between frames from [param from] to [param to], ms.
func _gaps(from: int, to: int) -> Array:
	var out: Array = []
	var last: int = from
	for at: int in _frames_at:
		if at <= from:
			continue
		if to > 0 and at > to:
			break
		out.append((at - last) / 1000.0)
		last = at
	return out


func _most(gaps: Array) -> float:
	var most: float = 0.0
	for gap: float in gaps:
		most = maxf(most, gap)
	return most


func _over(gaps: Array, ms: float) -> int:
	var count: int = 0
	for gap: float in gaps:
		if gap > ms:
			count += 1
	return count
