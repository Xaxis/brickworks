extends SceneTree
## sectgap: a section broken out keeps its place in the model, as a part
## standing there would (BrickLattice.kept_from). Every way a part can be put
## or moved there is tried with the section out, and each is refused; Put
## back then lands, and once it is back (or the break-out undone, or another
## model open) the place is free again. Nothing of it is written.
##
## The ghost red in the gap, Full at 1280 and Simple at 390 (two runs: a
## probe cannot resize its window under Xvfb; PROBE_SIZE=390x844 for Simple):
##
##   ~/.claude/claude-core/bin/gpu env MESA_VK_WSI_DEBUG=sw \
##     xvfb-run -a --server-args="-screen 0 1400x900x24" godot --path . --resolution 1280x800 \
##     --script src/dev/sectgap_probe.gd -- --pictures=DIR [--simple]
##
## And every case, without a window:
##
##   godot --headless --path . --script src/dev/sectgap_probe.gd -- --cases
##
## Runs on pre261 too (no method new here is called by name): there the gap
## takes a part each way, and Put back is refused.

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _sections: Sections
var _camera: Camera3D
var _assistant: Assistant
var _path: String = ""
## The tower's lower brick: the part of it a part put in the gap meets first.
var _low: int = 0
## Its home, and the box of the tower's whole home.
var _home: Transform3D
var _home_box: AABB
## The brick beside the tower, the model's own.
var _beside: int = 0
## The tower's upper brick and its home: on nothing but the lower's, so
## where it goes meets nothing of the model's but that kept place.
var _top: int = 0
var _top_home: Transform3D

## A 6 x 6 plate with a 2 x 4 brick on it and, behind it, a tower of two:
## the tower is the section, and it comes out upward (it stands on the plate
## and carries nothing), so a part aimed under it from the front lands on the
## plate's studs in its home.
const GAP := """0 FILE gap.ldr
0 Gap
0 Name: gap.ldr
0 Author: Brickworks
1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 4 0 -24 -20 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 16 0 -24 20 1 0 0 0 1 0 0 0 1 tower.ldr
0 STEP
0 NOFILE
0 FILE tower.ldr
0 Tower
0 Name: tower.ldr
0 Author: Brickworks
1 1 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
0 NOFILE
"""

## Another model: the plate and brick alone, where nothing is out.
const ALONE := """0 FILE alone.ldr
0 Alone
0 Name: alone.ldr
0 Author: Brickworks
1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 4 0 -24 -20 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
"""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _arg(name: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--%s" % name:
			return "1"
		if arg.begins_with("--%s=" % name):
			return arg.get_slice("=", 1)
	return fallback


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(150)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_sections = _shell.sections.sections
	_camera = _main.get("_camera")
	_assistant = Assistant.new()
	_assistant.library = _world.library
	_assistant.world = _world
	_assistant.builder = _builder
	root.add_child(_assistant)
	var pictures: String = _arg("pictures", "")
	if not pictures.is_empty():
		await _pictures(pictures, _arg("simple", "") != "")
	else:
		await _cases()
	print("")
	print("sectgap: %s" % ("0 FAILED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _open(text: String, name: String) -> void:
	_main.call("clear_model")
	await process_frame
	_store.open_text(text, name)
	await _frames(10)
	_store.title = name


func _edited() -> void:
	_main.call("_on_model_edited")
	await _frames(3)


## Open the gap model and break its tower out. False when it did not come out
## as this probe needs it (sideways, its home clear above).
func _out() -> bool:
	await _open(GAP, "sectgap.ldr")
	_path = ""
	_low = 0
	_beside = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if Assemblies.path_of(brick).is_empty():
			if brick.part_id == "3001":
				_beside = brick.id
		elif _low == 0 or brick.transform.origin.y < _world.get_brick(_low).transform.origin.y:
			_low = brick.id
			_path = Assemblies.path_of(brick)
	print("    %d parts; sub-assemblies %s; the tower's %s" % [_world.brick_count(),
		str(_shell.assemblies.paths()), _path])
	if _low == 0 or _beside == 0:
		_check("the gap model opened: a brick beside a tower (%d parts)" % _world.brick_count(), false)
		return false
	_home = _world.get_brick(_low).transform
	_top = 0
	for brick_id: int in _shell.assemblies.ids_under(_path):
		if brick_id != _low:
			_top = brick_id
			_top_home = _world.get_brick(brick_id).transform
	var mesh: Lbm.PartMesh = _world.library.mesh_for("3001")
	_home_box = AABB()
	var first: bool = true
	for brick_id: int in _shell.assemblies.ids_under(_path):
		var box: AABB = _world.get_brick(brick_id).transform * mesh.bounds
		_home_box = box if first else _home_box.merge(box)
		first = false
	_home_studs = _assistant.call("_to_studs", _world.get_brick(_low), null)
	var said: Dictionary = _sections.break_out(_path)
	await _edited()
	var offset: Vector3 = (_world.broken_out.get(_path, {}) as Dictionary).get("offset", Vector3.ZERO)
	var ok: bool = bool(said.get("ok", false)) and offset.length() > 1.0
	_check("the tower (%s) broke out (%s, offset %s)" % [_path, str(said.get("words", "")),
		offset], ok)
	return ok


func _put_back() -> bool:
	var said: Dictionary = _sections.put_back(_path)
	await _edited()
	return bool(said.get("ok", false)) and _world.broken_out.is_empty()


## How much of [param box] is in the tower's home, as a share of its volume.
func _in_home(box: AABB) -> float:
	var met: AABB = box.intersection(_home_box)
	return 0.0 if box.get_volume() <= 0.0 else met.get_volume() / box.get_volume()


## The ghost's box, the part in hand where it stands.
func _ghost_box() -> AABB:
	var mesh: Lbm.PartMesh = _world.library.mesh_for(_builder.held_part)
	return _builder.ghost_transform() * mesh.bounds if mesh != null else AABB()


## Onto the plate's studs in the middle of the gap, as a pointer over it
## does from in front and above (the view's 25 degrees): under the tower
## lifted out and clear of the brick beside, behind it.
func _aim_down() -> void:
	var floor_mid := Vector3(_home_box.get_center().x, _home_box.position.y, _home_box.get_center().z)
	# From the side away from the brick beside (+z in the world: LDraw's z
	# runs the other way).
	var back := Vector3(0.0, 400.0, -860.0)
	_builder.update_preview(floor_mid + back, -back.normalized())
	print("    aimed: the ghost at %s, %s" % [_builder.ghost_transform().origin,
		"may go" if _builder.can_place() else "red"])


func _cases() -> void:
	if not await _out():
		return
	var count: int = _world.brick_count()
	var saved: Array = [_store.to_text(_store.title, true), _store.to_text(_store.title),
		await _store.text_for_file(_store.title, "probe writing")]
	var history: int = (_builder.get("_history") as Array).size()
	var mesh: Lbm.PartMesh = _world.library.mesh_for("3001")

	# A person: the part in hand aimed into the gap and clicked.
	_main.call("_on_part_chosen", "3001")
	_builder.held_color = 4
	_aim_down()
	var share: float = _in_home(_ghost_box())
	_check("[click] the ghost stands in the gap (%.0f%% of it in the tower's home, at %s)"
		% [share * 100.0, _builder.ghost_transform().origin], share > 0.25)
	_check("[click] ...red", _builder.has_preview() and not _builder.can_place())
	_check("[click] ...the part in its way named is the one whose place it is (%d, the tower's %d)"
		% [_builder.room_blocker, _low], _builder.room_blocker in [_low, _top])
	var before: int = _world.brick_count()
	_check("[click] ...and a click there puts nothing down", _builder.place() == 0
		and _world.brick_count() == before)
	# A ghost aimed before the break out stood on the tower, red; one made
	# green some other way since is not put down by place() either.
	_builder.set("_ghost_transform", _home)
	_builder.set("_ghost_valid", true)
	before = _world.brick_count()
	_check("[place] a ghost left green in the gap puts nothing down", _builder.place() == 0
		and _world.brick_count() == before)
	_builder.hide_preview()

	# A script's put (Builder.put_part: the console's, a plugin's).
	before = _world.brick_count()
	_check("[put_part] a part put where the tower goes is refused",
		_builder.put_part("3001", 4, _home) == 0 and _world.brick_count() == before)

	# A figure in hand (Builder.figure_fits, the figure's ghost).
	_check("[figure] a figure's part does not fit where the tower's upper brick goes",
		not _builder.figure_fits([{"part": "3001", "at": Transform3D.IDENTITY}], _top_home))

	# The brick beside moved into the gap: by the arrows, and by a move
	# of the AI's or a script's (move_bricks).
	var was: Transform3D = _world.get_brick(_beside).transform
	_builder.clear_selection()
	_builder.select_brick(_beside, false)
	var by: Vector3 = _home.origin - was.origin
	var moved: int = _builder.move_selection_by(by)
	_check("[arrows] the brick beside, moved by %s into the gap, does not move (%d)" % [by, moved],
		moved == 0 and _world.get_brick(_beside).transform.is_equal_approx(was))
	_check("[arrows] ...and what refused it is the tower's (%s)" % str(_builder.refused_by),
		_builder.refused_by.has(_low) or _builder.refused_by.has(_top))
	_builder.clear_selection()
	moved = _builder.move_bricks({_beside: _home})
	_check("[move_bricks] moved there by a tool, it stays (%d)" % moved,
		moved == 0 and _world.get_brick(_beside).transform.is_equal_approx(was))

	# A copy in hand (paste, Duplicate, Into this model: Carry). Aimed, a
	# group rests on what is highest under it, the tower lifted over the
	# gap; a number typed takes it down into the gap (TypedEntry), and the
	# same cover asks the model there as an aim's does (Carry._meets_model).
	_builder.hold_copy(Carry.gather(_world, _world.library, [_beside]))
	_aim_down()
	var pinned: bool = _builder.pin_hand()
	var held_box: AABB = _builder.pinned_box()
	var down: Vector3 = _home_box.position - held_box.position
	var fits: bool = _builder.typed_hand(down, 0.0, 0.0, Vector3.RIGHT)
	_check("[paste] a copy in hand, typed %s from %s into the gap, does not fit (pinned %s)"
		% [down, held_box.position, pinned], pinned and not fits)
	_check("[paste] ...red", _builder.is_carrying() and not _builder.can_place())
	before = _world.brick_count()
	_check("[paste] ...and puts nothing down", _builder.place() == 0 and _world.brick_count() == before)
	_builder.unpin_hand()
	_builder.cancel_carry()

	# Grab: what a part swung or slid into the gap meets.
	var grab := Grab.new()
	grab.world = _world
	grab.builder = _builder
	grab.library = _world.library
	grab.bodies = Bodies.new()
	var met: PackedInt64Array = grab.call("_blocked", _beside, mesh, _top_home,
		_builder.boxes_for(mesh, _top_home))
	_check("[grab] a part grabbed where the tower's upper brick goes meets its place (%s)" % str(met),
		met.has(_top))

	# The AI designer (edit_model, as over MCP and the command socket): a
	# brick added where the tower goes, in the tool's own studs.
	_check("[ai] the tower's place is named in the tool's studs (%s)" % _home_studs,
		_home_studs != Vector3.INF)
	before = _world.brick_count()
	var said: String = await _say("edit_model", {"add": [{"part": "3001", "color": 4,
		"x": _home_studs.x, "y": _home_studs.y, "z": _home_studs.z, "rot": 0}]})
	_check("[ai] edit_model adding a brick where the tower goes is refused (%d parts, said: %s)"
		% [_world.brick_count(), said.left(300)], _world.brick_count() == before)
	_check("[ai] ...saying whose place it is", said.contains("goes back to"))

	# Brickify: its result lands beside all that is built and kept.
	var dialog := BrickifyDialog.new()
	dialog.world = _world
	dialog.library = _world.library
	var grid := _Grid.new()
	var spot: Vector2i = dialog.call("_clear_spot", grid)
	var area := Rect2(Vector2(spot) * BrickLattice.STUD, Vector2(grid.across, grid.deep) * BrickLattice.STUD)
	var home_area := Rect2(_home_box.position.x, _home_box.position.z, _home_box.size.x, _home_box.size.z)
	_check("[brickify] it would land clear of the tower's home (%s, home %s)" % [area, home_area],
		not area.grow(-0.5).intersects(home_area))
	dialog.free()

	await _edited()
	_check("[nothing made] the model has the parts it had (%d)" % _world.brick_count(),
		_world.brick_count() == count)
	_check("[nothing made] ...and no step to undo was kept by any of it (%d, was %d)"
		% [(_builder.get("_history") as Array).size(), history],
		(_builder.get("_history") as Array).size() == history)
	var now: Array = [_store.to_text(_store.title, true), _store.to_text(_store.title),
		await _store.text_for_file(_store.title, "probe writing")]
	_check("[bytes] Save, autosave and Export/Publish/.io's text are as before them",
		now == saved)

	# Its own: one part of the tower entered and moved into its home goes back
	# by the tower's offset, under the floor, and Put back could not land it:
	# refused for that (sgrev F3), not for its home, so nothing is named. The
	# whole tower entered moved partly back over its home goes back where it
	# came from (its offset takes the slide), and is free.
	_shell.assemblies.enter(_path)
	_builder.clear_selection()
	_builder.select_brick(_low, false)
	var low_was: Transform3D = _world.get_brick(_low).transform
	var back: Vector3 = _home.origin - low_was.origin
	moved = _builder.move_selection_by(back)
	_check("[own] in the tower entered, its brick alone moved by %s into its own home is refused, as it would go back below the ground, naming no part (%d, refused by %s)"
		% [back, moved, str(_builder.refused_by)], moved == 0 and _builder.refused_by.is_empty())
	if moved > 0:
		_builder.undo()
	_builder.clear_selection()
	var took: int = (_main.get("_verbs") as EditVerbs).select_by("all")
	var homeward: Vector3 = Vector3(0, 24, 0) if back.y > 0 else Vector3(0, -24, 0)
	moved = _builder.move_selection_by(homeward)
	_check("[own] in the tower entered, Select all takes the tower alone (%d) and its whole moved by %s towards its home moves (%d, refused by %s)"
		% [took, homeward, moved, str(_builder.refused_by)], took == 2 and moved == 2)
	if moved > 0:
		_builder.undo()
	# Turned whole: the offset takes a slide, never a turn, so the tower goes
	# back turned, across the brick beside its home. Refused, naming that
	# brick; up to sectgap4 let through, and Put back was then refused.
	_builder.clear_selection()
	(_main.get("_verbs") as EditVerbs).select_by("all")
	var turned: int = _builder.turn_selection(1)
	_check("[own] in the tower entered, its whole turned a quarter, which would go back across the brick beside its home, is refused naming that brick (%d, refused by %s)"
		% [turned, str(_builder.refused_by)], turned == 0 and _builder.refused_by.has(_beside))
	if turned > 0:
		_builder.undo()
	_builder.clear_selection()
	_shell.assemblies.enter("")
	await _edited()
	_builder.select_brick(_low, false)
	var whole: int = _builder.selection.size()
	var partly: Vector3 = back + Vector3(0, 24, 0)
	moved = _builder.move_selection_by(partly)
	_check("[own] the whole tower (%d parts) moved by %s, partly over its home, moves (%d)"
		% [whole, partly, moved], whole == 2 and moved > 0)
	if moved > 0:
		_builder.undo()
	_builder.clear_selection()
	await _edited()

	# What Put back says with a part where the tower goes, and Put every
	# section back the same: with each refused it said "nothing is broken
	# out", over MCP too (sectgap4). Nothing the person or a session does
	# stands a part there now, so the lattice is told the brick beside it
	# stands there, as a path round the reserve would leave it, and then told
	# again where it stands.
	var lattice: BrickLattice = _builder.lattice
	var cover: Array = lattice.cover_of(_beside)
	var to_home: Vector3 = _home.origin - _world.get_brick(_beside).transform.origin
	lattice.release(_beside)
	lattice.occupy_moved(_beside, cover, Vector3i(roundi(to_home.x / 2.0), roundi(to_home.y / 2.0),
		roundi(to_home.z / 2.0)))
	var one: Dictionary = _sections.put_back(_path)
	var said_one: String = str(one.get("words", ""))
	var every: String = (_shell.sections as SectionsUi).put_back_all()
	lattice.release(_beside)
	lattice.occupy_moved(_beside, cover, Vector3i.ZERO)
	_check("[put back] with a part where the tower goes, Put back is refused naming it (%s)" % said_one,
		not bool(one.get("ok", false)) and said_one.contains("(#%d)" % _beside)
		and not said_one.begins_with("something"))
	_check("[put back] ...and Put every section back says the same, the tower still out (%s)" % every,
		every == said_one and _world.broken_out.has(_path))

	_check("[put back] the tower goes back after all of it", await _put_back())
	_check("[put back] ...every part where it was", _world.get_brick(_low).transform.is_equal_approx(_home))
	var back_text: Array = [_store.to_text(_store.title, true), _store.to_text(_store.title),
		await _store.text_for_file(_store.title, "probe writing")]
	_check("[bytes] ...and what is written is what was written while it was out", back_text == saved)

	# Free again: put back, its place is the tower's own (no other keeps it):
	# moved off by a plain move, a part goes there.
	await _freed("put back", func() -> bool: return await _put_back())
	await _freed("the break-out undone", func() -> bool:
		var undone: bool = _builder.undo()
		await _edited()
		return undone and _world.broken_out.is_empty())
	if await _out():
		await _open(ALONE, "sectgap_alone.ldr")
		_check("[another model] opened, nothing is out", _world.broken_out.is_empty())
		_check("[another model] ...and a part goes where the tower's place was",
			_builder.put_part("3001", 4, _home) != 0)
	if await _out():
		_main.call("clear_model")
		await _frames(3)
		_check("[new] a new model: nothing out, a part goes there", _world.broken_out.is_empty()
			and _builder.put_part("3001", 4, _home) != 0)


## The tower out and back by [param back_how], then moved off: its place is
## free to the part put there.
func _freed(how: String, back_how: Callable) -> void:
	if not await _out():
		return
	_check("[%s] the tower is back" % how, await back_how.call())
	_builder.clear_selection()
	_builder.select_brick(_low, false)
	var moved: int = _builder.move_selection_by(Vector3(0, 0, 200))
	_builder.clear_selection()
	await _edited()
	var put: int = _builder.put_part("3001", 4, _home)
	_check("[%s] moved off after, its place takes a part (moved %d, put %d)" % [how, moved, put],
		moved > 0 and put != 0)


## Where the tower's lower brick is, in the AI's studs: read before it
## comes out, as the tool reads the model.
var _home_studs: Vector3 = Vector3.INF


func _say(tool: String, input: Dictionary) -> String:
	var answer: Variant = await _assistant.use_tool(tool, input)
	var text: String = ""
	if answer is Array:
		for block: Variant in answer:
			if block is Dictionary and (block as Dictionary).get("type", "") == "text":
				text += str((block as Dictionary)["text"])
	else:
		text = str(answer)
	return text.replace("\n", " / ")


class _Grid extends RefCounted:
	var across: int = 6
	var deep: int = 6


## The ghost red in the gap, in a window: Full (a pointer over it) or Simple
## (a part from the tray over it).
func _pictures(dir: String, simple: bool) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	if not await _out():
		return
	if simple:
		_main.call("use_controls", &"simple")
		await _frames(60)
	var all: AABB = _home_box
	var mesh: Lbm.PartMesh = _world.library.mesh_for("3001")
	for brick: BrickWorld.Brick in _world.bricks():
		all = all.merge(brick.transform * mesh.bounds)
	# From the side away from the brick beside (-z in the world, the way
	# --cases aims), so the gap is seen under the tower lifted out.
	_camera.call("look_from", Vector3(0.45, 0.55, -1.0))
	_camera.call("frame", all, 1.6)
	await _frames(90)
	var mid: Vector3 = _home_box.get_center()
	var floor_mid := Vector3(mid.x, _home_box.position.y + 1.0, mid.z)
	var at: Vector2 = _camera.unproject_position(floor_mid)
	var count: int = _world.brick_count()
	var size: Vector2i = DisplayServer.window_get_size()
	if simple:
		var layer: Control = _main.get("_simple")
		layer.call("_take", "3001")
		layer.call("_aim", at)
		await _frames(20)
		var share: float = _in_home(_ghost_box())
		_check("[simple %dx%d] the tray's part over the gap stands in it (%.0f%%)" % [size.x, size.y,
			share * 100.0], share > 0.25)
		_check("[simple] ...red", _builder.has_preview() and not _builder.can_place())
		await _shot(dir, "sectgap_simple_%dx%d.png" % [size.x, size.y])
		layer.call("_drop_from_tray", at, at)
		await _frames(10)
		var drop: Dictionary = layer.get("last_drop")
		_check("[simple] let go there, nothing goes down (%s)" % str(drop.get("why", "")),
			_world.brick_count() == count and (drop.get("put", []) as Array).is_empty())
	else:
		_main.call("_on_part_chosen", "3001")
		_builder.held_color = 4
		# The pointer over the gap, as the app keeps it from a pointer event
		# (Main._pointer): every refresh aims from Main's pointer, and with
		# none set it is the window's own, wherever the system left it,
		# which took the ghost to the floor beside within two frames of an
		# aim made straight at the builder.
		_main.set("_system_at", _main.get_viewport().get_mouse_position())
		_main.set("_pointer_at", at)
		_main.call("_refresh_preview", at)
		await _frames(20)
		var share: float = _in_home(_ghost_box())
		_check("[full %dx%d] the ghost over the gap stands in it (%.0f%%, at %s, aimed at %s)" % [
			size.x, size.y, share * 100.0, _builder.ghost_transform().origin, at], share > 0.25)
		_check("[full] ...red", _builder.has_preview() and not _builder.can_place())
		await _shot(dir, "sectgap_full_%dx%d.png" % [size.x, size.y])
		_check("[full] a click there puts nothing down", _builder.place() == 0
			and _world.brick_count() == count)
	_check("[pictures] the tower goes back", await _put_back())


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = dir.path_join(name)
	image.save_png(path)
	print("    picture: %s" % path)
