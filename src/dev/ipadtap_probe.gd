## ipadtap: in Simple a tap on the model with a brick in hand always does what
## the line says, "Tap it to put it down · drag it to move it", or says why
## not (ipadtap, 2026-12-04). devicewalk on an iPad, upright and on its side
## (rel-m374 and live): the tray's 2 x 4, two taps beside the first brick put
## no brick down; the ghost the first tap showed stood where the second tap
## did not reach it, and the second tap only showed it there again.
##
##   godot --path . --resolution 1180x820 --script src/dev/ipadtap_probe.gd -- --tablet
##   PROBE_SIZE=1180x820 tools/probe.sh ipadtap_probe -- --tablet
##   PROBE_SIZE=820x1180 tools/probe.sh ipadtap_probe -- --tablet
##   PROBE_SIZE=390x844 tools/probe.sh ipadtap_probe
##
## Every press is a touch through the window, as a finger's. --pictures=DIR
## where the pictures go (res://shots/ipadtap unless said).
##   walk   devicewalk's act: a fresh sketch with a notice over it, the tray's
##          2 x 4 taken, then at the model's middle, 80 points right of it
##          and 80 left, two taps each: one brick down at each spot
##   scan   with a brick on the plate, at points over the whole model's room:
##          a tap shows the ghost, a second tap at the same point puts it
##          down where it showed, or says why it cannot; never nothing
##   ghost  a tap on the ghost itself where it stands puts it down there
##   laying a tap on the model while it is still laid in, a brick in hand:
##          nothing down, and why said (it said nothing)
## One ok or FAIL line per check; exits 1 on any FAIL.
extends "res://src/dev/simplep1_probe.gd"


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("ipadtap_probe: needs a window")
		quit(1)
		return
	_args()
	_pictures = "res://shots/ipadtap/" if _pictures == "res://shots/simplep1/" else _pictures
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Phone._on = 1
	Phone._wide = _tablet
	ShellPrefs.put("controls", "simple")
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
	await _frames(20)
	_camera = _main.get("_camera")
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_verbs = _main.get("_verbs")
	_store = _main.get("_store")
	_library = _main.get("_library")
	_store.keeps = false
	_simple = _main.get("_simple")
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	print("ipadtap_probe: a %s window, %s, the room %s at %.3f" % [_size, "tablet" if _tablet else "phone",
		str(root.get_visible_rect().size), root.content_scale_factor])
	if not _check("Simple's layer is up over the studio", _simple != null and _simple.is_visible_in_tree()):
		quit(1)
		return
	print("\nwalk: devicewalk's three spots, two taps each")
	await _walk_spots()
	print("\nscan: a second tap where the first showed the ghost")
	await _scan()
	print("\nghost: a tap on the ghost where it stands")
	await _on_the_ghost()
	print("\nlaying: a tap while the model is still laid in")
	await _while_laying()
	print("\nipadtap_probe: %s" % ["all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


## A notice over the model, as a first visit has ("Show the assistant", the
## month's challenge): the strip takes the model's top, and the view is
## framed under it.
func _notice() -> void:
	var notes: Control = (_main.get("_notices") as Control).get_child(0)
	if notes.find_child("IpadtapNotice", false, false) != null:
		return
	var note := Button.new()
	note.name = "IpadtapNotice"
	note.text = "Winter village · 29 days left"
	note.focus_mode = Control.FOCUS_NONE
	notes.add_child(note)
	_main.call("_show_notices")
	await _frames(6)


## The tray's 2 x 4 in hand, red, by a tap on its tile as a finger does.
func _take_2x4() -> void:
	var tile: Control = _simple.call("tile_of", "3001")
	if tile == null:
		_check("the tray has the 2 x 4", false)
		return
	await _tap_at(tile.get_global_rect().get_center())
	await _frames(3)


## One tap at [param at], down and up with no travel, as devicewalk's
## touchscreen.tap; what it did, read from the layer.
func _one_tap(at: Vector2) -> Dictionary:
	var hit: BrickLattice.Hit = _builder.lattice.raycast(_camera.ray_origin(at), _camera.ray_normal(at))
	var before: int = _world.brick_count()
	_say_nothing()
	_touch(0, at, true)
	await process_frame
	_touch(0, at, false)
	await _frames(3)
	var drop: Dictionary = _simple.get("last_drop")
	return {"put": _world.brick_count() - before, "waits": bool(_simple.call("ghost_waits")),
		"hint": str(_simple.call("hint")), "said": _said(), "drop": drop,
		"on_ghost": bool(_simple.call("_on_ghost", at)),
		"ghost": _builder.ghost_transform().origin if _builder.has_preview() else null,
		"ghost_rect": _simple.call("ghost_rect"),
		"hit": [hit.brick_id, hit.cell, hit.normal] if hit.is_valid() else []}


func _said_of(one: Dictionary) -> String:
	return "put %d, ghost %s at %s, rect %s, on it %s, hit %s, line \"%s\", said \"%s\", drop %s" % [
		int(one["put"]), "waits" if bool(one["waits"]) else "none", str(one["ghost"]),
		str(one["ghost_rect"]), str(one["on_ghost"]), str(one["hit"]), str(one["hint"]),
		str(one["said"]), JSON.stringify(one["drop"])]


## Two taps at [param at], as devicewalk gives a spot: the bricks put down.
func _two_taps(at: Vector2, label: String) -> int:
	var first: Dictionary = await _one_tap(at)
	print("    %s tap 1 at %s: %s" % [label, str(at.round()), _said_of(first)])
	if int(first["put"]) > 0:
		return int(first["put"])
	var second: Dictionary = await _one_tap(at)
	print("    %s tap 2 at %s: %s" % [label, str(at.round()), _said_of(second)])
	return int(second["put"])


func _walk_spots() -> void:
	await _fresh()
	await _notice()
	await _press_fit()
	await _take_2x4()
	_check("the tray's 2 x 4 in hand", str(_simple.call("chosen_brick")) == "3001")
	await _shot("walk_0_taken")
	# devicewalk's middle: the middle of what is built, on the screen, taken
	# once before the first tap (Main._layout_for_page's "centre"); its steps
	# are 80 CSS points on a tablet, 55 on a phone.
	var mid: Vector2 = _camera.unproject_position((_main.call("_built_bounds") as AABB).get_center())
	var step: float = (55.0 if DisplayServer.window_get_size().x < 600 else 80.0) \
		* root.get_visible_rect().size.x / float(DisplayServer.window_get_size().x)
	var n: int = 0
	for dx: float in [0.0, step, -step]:
		n += 1
		var at := Vector2(mid.x + dx, mid.y)
		var put: int = await _two_taps(at, "spot %d" % n)
		await _seat_done()
		await _shot("walk_%d_spot" % n)
		_check("spot %d (%s): two taps put one brick down (%d)" % [n, str(at.round()), put], put == 1)


## Points over the whole model's room, a brick on the plate's middle: two taps
## at each put a brick down, or the second says why it cannot. Each put is
## undone before the next point.
func _scan() -> void:
	await _fresh()
	await _notice()
	await _press_fit()
	await _take_2x4()
	var mid: Vector2 = _camera.unproject_position((_main.call("_built_bounds") as AABB).get_center())
	await _two_taps(mid, "the first brick")
	await _seat_done()
	var room: Rect2 = _simple.call("model_room", root.get_visible_rect())
	var dead: Array[String] = []
	var points: int = 0
	var put_count: int = 0
	var said_count: int = 0
	for row: int in 7:
		for col: int in 9:
			var at := room.position + room.size * Vector2((col + 0.5) / 9.0, (row + 0.5) / 7.0)
			if bool(_main.call("_over_panel_at", at)) or bool(_simple.call("_over_ui", at)):
				continue
			points += 1
			var count: int = _world.brick_count()
			var first: Dictionary = await _one_tap(at)
			var done: Dictionary = first
			if int(first["put"]) == 0 and str(first["said"]).is_empty():
				done = await _one_tap(at)
			if int(done["put"]) > 0:
				put_count += 1
				await _seat_done()
				(_main.get("_shell") as Shell).run_key("undo")
				await _frames(3)
				if _world.brick_count() != count:
					_check("undo took the scan's brick back at %s" % str(at.round()), false)
			elif not str(done["said"]).is_empty():
				said_count += 1
			else:
				dead.append("%s: %s" % [str(at.round()), _said_of(done)])
			if not str(_simple.call("chosen_brick")) == "3001":
				await _take_2x4()
	for one: String in dead.slice(0, 12):
		print("    dead at %s" % one)
	_check("a second tap where the first showed the ghost puts it down or says why: %d points, %d put, %d said why, %d dead"
		% [points, put_count, said_count, dead.size()], dead.is_empty() and points > 20)


## Shown by a tap, the ghost tapped where it stands: down there.
func _on_the_ghost() -> void:
	await _fresh()
	await _press_fit()
	await _take_2x4()
	var mid: Vector2 = _camera.unproject_position((_main.call("_built_bounds") as AABB).get_center())
	var first: Dictionary = await _one_tap(mid)
	var shown: Transform3D = _builder.ghost_transform()
	var rect: Rect2 = _simple.call("ghost_rect")
	var second: Dictionary = await _one_tap(rect.get_center())
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	_check("a tap on the ghost puts it down where it showed (%s; %s)" % [_said_of(first), _said_of(second)],
		int(second["put"]) == 1 and put.size() == 1
		and _world.get_brick(int(put[0])).transform.origin.is_equal_approx(shown.origin))


## A tap with a brick in hand while the model is still being laid in (the
## store's laying, as a model opened over frames holds it): nothing goes
## down, and the line says why. The store's laying is held for the tap
## alone, as an opening holds it.
func _while_laying() -> void:
	await _fresh()
	await _press_fit()
	await _take_2x4()
	var mid: Vector2 = _camera.unproject_position((_main.call("_built_bounds") as AABB).get_center())
	_store.set("_laying_in", _world.generation())
	var held: bool = _store.laying
	var tapped: Dictionary = await _one_tap(mid)
	_store.set("_laying_in", -1)
	_check("a tap while the model is laid in puts nothing down and says why (%s)" % _said_of(tapped),
		held and int(tapped["put"]) == 0 and not str(tapped["said"]).is_empty())
