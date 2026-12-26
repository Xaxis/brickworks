## The offer to seat an old model's loose parts (SeatOffer), as a person meets
## it: handbuild_probe's until reds18 retired it, re-homed here in reds19.
##
##   godot --path . --resolution 1280x720 --script src/dev/seat_offer_probe.gd
##   tools/probe.sh seat_offer_probe
##
## An old model is written as Brickworks saved models before 10 October
## 2026: headed "0 Author: Brickworks", parts drawn inside their footprint put
## where the old corner rule put them, a fraction of a stud off their studs,
## beside a brick on its studs. Opened as File › Open opens a file
## (ModelBar.open_with_progress, then opened, in a tab of its own), it is
## asked about in one question (a BwDialog) saying how many; a click on "Seat
## them on their studs" seats them and the question goes; every part then
## stands on stud middles; one Ctrl+Z puts them back as saved. A model on its
## studs, opened the same way, is asked nothing; and so is the same old model
## in a file someone else wrote, its parts left where its author put them
## (uxplan15 F2: the official 10179-1.mpd was asked, and the default moved
## its author's part). And their file with no Author line, written afresh by
## a Save (a copy of its sub-model made unique), gains none, in any of its
## sub-models: it was headed "0 Author: Brickworks" and opened again as the
## app's own, asked about and its default moving their parts (the looseask
## review's F2), with no header lines and with "0 !LDRAW_ORG" alone.
## And the file an older build wrote whole for such a file
## (fixtures/looseask_legacy.mpd): its own model headed "0 !LDRAW_ORG" alone,
## each sub-model "0 Author: Brickworks". Someone else's, asked nothing; saved
## unedited it is the file byte for byte; a copy made unique writes its
## header once and keeps the sub-models' own Author lines (the looseask
## recheck's NEW 1: the open read the model's head, the writer the first
## Author line anywhere, and "0 !LDRAW_ORG" was written twice).
## bigmodel_probe only times SeatOffer.check on a big model.
extends SceneTree

var _failures: int = 0
var _main: Node
var _bar: ModelBar


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	ShellPrefs.kept_by_a_check = _own_data_folder()
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("  seat_offer probe: SKIPPED — a button is pressed, so it needs a window")
		quit(3)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_bar = _main.get("_bar")
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	print("  seating an old model's parts, in a %d x %d window" % [size.x, size.y])
	await _old_model()
	await _on_its_studs()
	await _someone_elses()
	await _no_author(PackedStringArray())
	await _no_author(PackedStringArray(["0 !LDRAW_ORG Unofficial_Model"]))
	await _legacy()
	print("")
	print("seat_offer probe: %s" % ("an old model's loose parts offered, seated in a click, one undo back"
		if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## The lines of a model with parts off their studs as the old corner rule
## put them, beside a brick on its studs, under [param head]: [those lines,
## how many parts are off].
func _loose_model(head: PackedStringArray) -> Array:
	var builder: Builder = _main.get("_builder")
	var library: PartLibrary = _main.get("_library")
	var footprint := Footprint.new(builder)
	var lines := PackedStringArray(head)
	var off: int = 0
	var x: float = -100.0
	for part: String in ["30503", "2417", "3680", "2335", "6064", "4495"]:
		var mesh: Lbm.PartMesh = await _mesh(library, part)
		if mesh == null:
			continue
		var error: Vector3 = _old_error(builder, footprint, mesh, part)
		if error == Vector3.ZERO:
			continue
		var good: Variant = _seated_near(mesh, Vector3(x, 8, 60))
		if good == null:
			continue
		var old: Transform3D = (good as Transform3D).translated(-error)
		lines.append("1 7 %s %s.dat" % [LdrModel._line_numbers(old), part])
		off += 1
		x += 120.0
	lines.append("1 4 %s 3001.dat" % LdrModel._line_numbers(Transform3D(Basis.IDENTITY, Vector3(-100, 24, -60))))
	return [lines, off]


## An old model of the app's own with parts off their studs, opened as a file
## is: offered, seated by a click, undone in one. Headed as every save before
## 10 October 2026 headed it (ModelStore.to_text then wrote
## LdrModel.write_ldr(placements, title, "Brickworks")).
func _old_model() -> void:
	var library: PartLibrary = _main.get("_library")
	var made: Array = await _loose_model(PackedStringArray(["0 Old model", "0 Name: old_model.ldr",
		"0 Author: Brickworks", ""]))
	var off: int = made[1]
	_check("an old model with parts off their studs (%d of them)" % off, off >= 2)
	var offer: SeatOffer = _main.get("_seat_offer")
	if not await _open_file("old.ldr", "\n".join(made[0]) + "\n"):
		return
	var seat: Button = null
	for _n: int in 300:
		seat = offer.controls_by_name().get("seat_parts")
		if seat != null and seat.is_visible_in_tree():
			break
		await process_frame
	_check("opening it offers to seat them", offer.showing() and seat != null and seat.is_visible_in_tree())
	_check("...saying how many (%s)" % offer._words, offer._words.begins_with("%d parts" % off))
	await _shot("seat_offer")
	var before: Array = _snapshot()
	if seat != null:
		await _click(seat.get_global_rect().get_center())
	await _settle()
	_check("one click seats them and the question goes (%s)" % _status(), not offer.showing()
		and offer.controls_by_name().is_empty() and _snapshot() != before)
	var seated: bool = true
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	for brick: BrickWorld.Brick in world.bricks():
		if store.scenery.has(brick.id):
			continue
		var sits: float = Seating.off_the_studs(library.mesh_for(brick.part_id), brick.transform)
		if sits > 0.5:
			print("    still off its studs: %s by %.2f" % [brick.part_id, sits])
			seated = false
	_check("every part now stands on stud middles", seated)
	await _key(KEY_Z, true)
	await _settle()
	_check("one Ctrl+Z puts them back as they were saved", _snapshot() == before)


## A model on its studs, opened the same way: nothing asked.
func _on_its_studs() -> void:
	var offer: SeatOffer = _main.get("_seat_offer")
	var text: String = "0 On its studs\n0 Name: good.ldr\n0 Author: a builder\n1 4 %s 3001.dat\n" % LdrModel._line_numbers(
		Transform3D(Basis.IDENTITY, Vector3(-60, 24, 20)))
	if not await _open_file("good.ldr", text):
		return
	await _frames(30)
	_check("a model on its studs is asked nothing (%d parts in it)" % _snapshot().size(),
		_snapshot().size() == 1 and not offer.showing() and offer.controls_by_name().is_empty())


## The same parts off their studs in a file someone else wrote, its Author
## not Brickworks as an official model's is: opened as File › Open opens it,
## nothing asked, and every part where its file put it. Only the app's own
## models were saved by the old corner rule.
func _someone_elses() -> void:
	var offer: SeatOffer = _main.get("_seat_offer")
	var made: Array = await _loose_model(PackedStringArray(["0 Their model", "0 Name: theirs.ldr",
		"0 Author: A Builder [abuilder]"]))
	if not await _open_file("theirs.ldr", "\n".join(made[0]) + "\n"):
		return
	await _frames(60)
	var asked: bool = offer.showing() or not offer.controls_by_name().is_empty()
	for dialog: BwDialog in BwDialog.open_now():
		asked = asked or dialog.title == tr("Loose parts")
	_check("a file someone else wrote, %d parts off their studs, is asked nothing" % int(made[1]),
		int(made[1]) >= 2 and not asked)
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var still: int = Seating.misplaced(world, _main.get("_builder"), store.scenery).size()
	_check("...every part where its file put it (%d of %d still off their studs)" % [still, int(made[1])],
		still == int(made[1]))
	await _shot("someone_elses")


## Their parts off their studs in an .mpd with no Author line, headed only by
## [param extra], its bay placed three times: opened, nothing asked; a bay
## made a copy of its own, so Save writes it afresh: no Author line in it,
## in any sub-model; that written file opened again, nothing asked, every
## part where the file put it.
func _no_author(extra: PackedStringArray) -> void:
	var store: ModelStore = _main.get("_store")
	var shell: Shell = _main.get("_shell")
	var offer: SeatOffer = _main.get("_seat_offer")
	var head := PackedStringArray(["0 FILE their.ldr", "0 Their shelf", "0 Name: their.ldr"])
	head.append_array(extra)
	head.append("")
	var made: Array = await _loose_model(head)
	var lines: PackedStringArray = made[0]
	for x: int in [0, 80, 160]:
		lines.append("1 16 %d 0 200 1 0 0 0 1 0 0 0 1 bay.ldr" % x)
	lines.append("")
	lines.append_array(PackedStringArray(["0 FILE bay.ldr", "0 Bay", "0 Name: bay.ldr"]))
	lines.append_array(extra)
	lines.append_array(PackedStringArray(["", "1 72 0 0 0 1 0 0 0 1 0 0 0 1 3034.dat",
		"1 4 0 -8 0 1 0 0 0 1 0 0 0 1 3001.dat"]))
	var named: String = "their_%d.mpd" % extra.size()
	if not await _open_file(named, "\n".join(lines) + "\n"):
		return
	store = _main.get("_store")
	shell = _main.get("_shell")
	_check("their file with no Author line (%d header lines) is asked nothing, %d parts off their studs"
		% [extra.size(), int(made[1])], store.someone_elses and not offer.showing() and int(made[1]) >= 2)
	var bays: Array = []
	for path: String in shell.assemblies.paths():
		if path.get_slice("#", 0).to_lower() == "bay":
			bays.append(path)
	bays.sort()
	_check("...its bay placed %d times" % bays.size(), bays.size() == 3)
	if bays.size() != 3:
		return
	shell.verbs.make_unique(bays[2])
	await _settle()
	var saved: String = store.saved_text()
	var authors := PackedStringArray()
	for line: String in saved.split("\n"):
		if line.strip_edges().to_upper().begins_with("0 AUTHOR:"):
			authors.append(line.strip_edges())
	_check("...a bay made unique, Save writes it afresh (%s) with no Author line in any sub-model %s"
		% [str(store.get("last_whole")), str(authors)], not str(store.get("last_whole")).is_empty()
		and authors.is_empty())
	if not await _open_file("their_saved_%d.mpd" % extra.size(), saved):
		return
	await _frames(30)
	store = _main.get("_store")
	var still: int = Seating.misplaced(_main.get("_world"), _main.get("_builder"), store.scenery).size()
	_check("...that file opened again is asked nothing (%s), every part where it put them (%d of %d off their studs)"
		% ["asked" if offer.showing() else "not asked", still, int(made[1])],
		store.someone_elses and not offer.showing() and still == int(made[1]))
	await _shot("no_author_%d" % extra.size())
	offer.dismiss()


## The legacy file: someone else's, kept, its header once and its
## sub-models' Author lines as it has them after a whole write.
func _legacy() -> void:
	var text: String = FileAccess.get_file_as_string("res://src/dev/fixtures/looseask_legacy.mpd")
	var offer: SeatOffer = _main.get("_seat_offer")
	if not await _open_file("legacy.mpd", text):
		return
	var store: ModelStore = _main.get("_store")
	var shell: Shell = _main.get("_shell")
	_check("the older build's whole write of their file is someone else's, asked nothing",
		store.someone_elses and not offer.showing())
	var unedited: String = store.saved_text()
	_check("...saved unedited, the file byte for byte (%d of %d chars)" % [unedited.length(), text.length()],
		unedited == text)
	var bays: Array = []
	for path: String in shell.assemblies.paths():
		if path.get_slice("#", 0).to_lower() == "bay":
			bays.append(path)
	bays.sort()
	_check("...its bay placed %d times" % bays.size(), bays.size() == 2)
	if bays.size() != 2:
		return
	shell.verbs.make_unique(bays[1])
	await _settle()
	var saved: String = store.saved_text()
	var head_lines: int = 0
	var section: String = ""
	var authors := PackedStringArray()
	for line: String in saved.split("\n"):
		var said: String = line.strip_edges()
		if said.begins_with("0 FILE "):
			section = said.substr(7)
		elif said == "0 !LDRAW_ORG Unofficial_Model" and section == "their.ldr":
			head_lines += 1
		elif said.begins_with("0 Author:"):
			authors.append("%s: %s" % [section, said])
	_check("...a bay made unique, written afresh (%s): its header once (%d), the Author lines its sub-models had kept %s"
		% [str(store.get("last_whole")), head_lines, str(authors)],
		not str(store.get("last_whole")).is_empty() and head_lines == 1
		and authors == PackedStringArray(["bay_2.ldr: 0 Author: Brickworks", "bay.ldr: 0 Author: Brickworks"]))


## [param text] written to a file of this run's own and opened as File ›
## Open opens what is chosen (doctabs_probe's way): in a tab of its own, and
## followed as an open is (ModelBar.opened).
func _open_file(name: String, text: String) -> bool:
	var path: String = ProjectSettings.globalize_path("user://" + name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var by: Builder.Intent = Builder.carry()
	if not await _bar.ask_to_replace("“%s”" % name, by):
		_check("File › Open goes ahead with %s" % name, false)
		return false
	var landed: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(path))
	var placed: int = landed if landed is int else -1
	_check("%s opens (%d parts)" % [name, placed], placed > 0)
	if placed <= 0:
		return false
	_bar.opened.emit(placed)
	await _settle()
	return true


func _mesh(library: PartLibrary, part: String) -> Lbm.PartMesh:
	for _n: int in 600:
		var mesh: Lbm.PartMesh = library.mesh_for(part)
		if mesh != null:
			return mesh
		await process_frame
	return null


## How far the old corner rule put [param part] from its place: its cover's
## corner against its footprint's.
func _old_error(builder: Builder, footprint: Footprint, mesh: Lbm.PartMesh, part: String) -> Vector3:
	var cover := Vector3i(0x7FFFFFFF, 0, 0x7FFFFFFF)
	for cell: Vector3i in builder._cells_for(mesh, Transform3D.IDENTITY):
		cover = Vector3i(mini(cover.x, cell.x), 0, mini(cover.z, cell.z))
	var start: Vector3i = footprint._corner_cell(mesh, part, Basis.IDENTITY)
	return Vector3((cover.x - start.x) * BrickLattice.CELL, 0.0, (cover.z - start.z) * BrickLattice.CELL)


## A place near [param near] where the part's studs are on stud middles.
func _seated_near(mesh: Lbm.PartMesh, near: Vector3) -> Variant:
	for i: int in 10:
		for k: int in 10:
			var at := Transform3D(Basis.IDENTITY, near + Vector3(i * 2.0, 0, k * 2.0))
			if Seating.off_the_studs(mesh, at) <= 0.01:
				return at
	return null


## Every part of the model shown, by what it is and where, so two states
## compare by value.
func _snapshot() -> Array:
	var out: Array = []
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	for brick: BrickWorld.Brick in world.bricks():
		if not store.scenery.has(brick.id):
			out.append("%s %d %s" % [brick.part_id, brick.color_code, LdrModel._line_numbers(brick.transform)])
	out.sort()
	return out


func _status() -> String:
	return str((_main.get("_shell") as Shell).status.fields()["message"])


# -- a person's hands ----------------------------------------------------------


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


## A move onto [param at], then a press and a release there: the pointer
## warped first, as a Button counts a press only while hovered.
func _click(at: Vector2) -> void:
	var point: Vector2 = _as_event(at)
	Input.warp_mouse(point)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	Input.parse_input_event(motion)
	await _frames(3)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = point
		event.global_position = point
		Input.parse_input_event(event)
		await _frames(2 if down else 4)


func _key(code: Key, command: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(10)
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path("res://shots/seat_offer/%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


## Whether user:// is this run's own (probe.sh's XDG_DATA_HOME), never the
## person's.
func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()
