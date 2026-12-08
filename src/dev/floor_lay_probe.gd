## floor_lay: a baseplate floor lays its scenery plate (apphunt2, 12-07).
##
##   godot --headless --path . --script src/dev/floor_lay_probe.gd
##
## siteshots2's stability scene: neither View › Floor › Baseplate 32 × 32
## nor a file's FLOOR line laid a scenery plate under the tipping arm. The
## app was right; the docs' windows opened with Main._open alone, which leaves
## the floor to its caller, and never said the bar had opened: the arm
## (Brickworks' own file, no FLOOR line) stood on the floor new models get, a
## dark green 32 × 32, with nothing laid, so the menu's 32 × 32 and Dark green
## were that floor already and did nothing. docs_shots_probe's open step now
## opens as File, Open does and refuses a picture whose floor is not laid.
## Here, opened as File, Open opens (Main._open, then the bar's opened, as
## that step does) and the commands run as a menu runs them (Shell.run):
##   - Brickworks' own file with no FLOOR line: its plate laid as it opens,
##     and still there after Baseplate 32 × 32 and Dark green;
##   - a file on the grid, then Baseplate 32 × 32 and Dark green;
##   - a file whose FLOOR line says a dark green 32 × 32.
## Each time: the floor a baseplate, one scenery 3811 (32 × 32) in its colour
## under the arm, the arm not moved, and an open leaves nothing to save.
extends SceneTree

const MODELS := "user://models/"
const ARM := """0 An arm reaching past its base
0 Name: floor_lay_arm.ldr
0 Author: floor_lay_probe
1 4 0 -8 0 1 0 0 0 1 0 0 0 1 3031.dat
1 4 20 -32 0 1 0 0 0 1 0 0 0 1 3003.dat
1 4 20 -56 0 1 0 0 0 1 0 0 0 1 3003.dat
1 4 100 -64 0 1 0 0 0 1 0 0 0 1 3832.dat
"""

var _failures: int = 0
var _main: Node
var _store: ModelStore
var _world: BrickWorld


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 900:
		await process_frame
		_world = _main.get("_world")
		if _world != null and _world.brick_count() > 1 and _main.get("_shell") != null:
			break
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_store = _main.get("_store")
	var shell: Shell = _main.get("_shell")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	_write(MODELS + "floor_lay_own.ldr", ARM.replace("floor_lay_probe", "Brickworks")
		.replace("floor_lay_arm", "floor_lay_own"))
	_write(MODELS + "floor_lay_arm.ldr", ARM.replace("0 Author: floor_lay_probe\n",
		"0 Author: floor_lay_probe\n0 !BRICKWORKS FLOOR GRID\n"))
	_write(MODELS + "floor_lay_plate.ldr", ARM.replace("0 Author: floor_lay_probe\n",
		"0 Author: floor_lay_probe\n0 !BRICKWORKS FLOOR BASEPLATE 32 32 288\n").replace("floor_lay_arm", "floor_lay_plate"))

	print("\n== Brickworks' own file, no FLOOR line (the docs' tipping arm)")
	await _opened(MODELS + "floor_lay_own.ldr")
	_plate_under("as it opens, on the floor new models get", _arm(), ModelFloor.preferred().colour)
	var arm: String = _arm()
	await _menu(shell, ["floor_32", "floor_colour_288"])
	_plate_under("after Baseplate 32 × 32 and Dark green", arm, 288)

	print("\n== on the grid, then View › Floor › Baseplate 32 × 32 and Dark green")
	await _opened(MODELS + "floor_lay_arm.ldr")
	_check("the arm opens on the grid (%s, %d scenery)" % [_store.model_floor.words(), _store.scenery.size()],
		_store.model_floor.kind == ModelFloor.GRID and _store.scenery.is_empty())
	arm = _arm()
	await _menu(shell, ["floor_32", "floor_colour_288"])
	_plate_under("after the menu", arm, 288)

	print("\n== a file's FLOOR line: a dark green 32 × 32")
	await _opened(MODELS + "floor_lay_plate.ldr")
	_plate_under("as it opens", _arm(), 288)

	print("")
	print("floor_lay: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## [param path] opened as File, Open and the docs' windows open one, and
## settled: nothing to save, the floor laid being the open's own.
func _opened(path: String) -> void:
	var placed: int = int(_main.call("_open", path))
	if placed > 0:
		(_main.get("_bar") as ModelBar).opened.emit(placed)
	for _n: int in 3000:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(30)
	_check("%s opened (%d parts), nothing to save" % [path.get_file(), placed],
		placed > 0 and not _store.has_unsaved_work())


## [param commands] run as a menu runs them, each settled.
func _menu(shell: Shell, commands: Array) -> void:
	for command: String in commands:
		var ran: bool = shell.run(command)
		await _frames(60)
		_check("%s ran (%s)" % [command, "yes" if ran else shell.why_not(command)], ran)


## Where the arm's parts are, the scenery left out.
func _arm() -> String:
	var lines := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			lines.append("%s %s" % [brick.part_id, brick.transform.origin.snapped(Vector3.ONE * 0.1)])
	lines.sort()
	return "\n".join(lines)


## The floor a baseplate, a scenery 3811 in [param colour] under the arm, the
## arm where it was ([param arm]).
func _plate_under(when: String, arm: String, colour: int) -> void:
	var plates := PackedStringArray()
	for brick_id: int in _store.scenery:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick != null:
			plates.append("%s/%d at %s" % [brick.part_id, brick.color_code, brick.transform.origin])
	var floor_layer: FloorLayer = _main.get("_floor")
	_check("%s: the floor a baseplate (%s), its plate laid as scenery: %s (waiting on %s)" % [when,
		_store.model_floor.words(), ", ".join(plates) if not plates.is_empty() else "none",
		str((floor_layer.get("_waiting") as Dictionary).keys()) if floor_layer != null else "?"],
		_store.model_floor.is_plate() and plates.size() == 1 and plates[0].begins_with("3811/%d " % colour))
	_check("%s: the arm where it was" % when, _arm() == arm)
