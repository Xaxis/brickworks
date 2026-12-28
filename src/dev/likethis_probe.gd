## Like this: the parts of a part's footprint and kind, and a swap from them
## in three actions (docs/APP_UX.md B5), where a person meets it now: Replace…
## on a part's menu shows it in the parts browser.
##
##   godot --path . --resolution 1400x900 --script src/dev/likethis_probe.gd
##   tools/probe.sh likethis_phone_probe     laid out for a phone, 390 x 844
##   tools/probe.sh likethis_tablet_probe    laid out for a tablet, 1024 x 768
##
## Fits answered what goes on a part; nothing answered what could stand in its
## place, so a person swapping a 2 x 4 brick for a 2 x 4 plate, a tile or a
## printed one searched for it by name. Studio has Find alternatives and a
## Replace that offers parts of a similar size. The app is opened as a person
## opens it, and everything is done through the window.
##
## Until 12-06 Like this was a chip in the parts bin, after Fits, and this
## probe read the bin. Under the studio's frame the bin is made but never in
## sight (startcost: its list and chips are not even built), and the parts
## browser in its place (PartsDock) has no Like this chip: Replace… shows
## Like this there, listed and swapped by the bin's own (ngint, 575548471). So
## the probe read a chip nobody can see and failed at it on every build
## since; it reads the browser a person sees:
##
## * ten parts across kinds, written before the change and not tuned on it,
##   each put down, and Replace… chosen on its menu: a 2 x 4 brick, a 1 x 2
##   plate, a 2 x 2 tile, a 45 degree slope, a 1 x 1 round plate, a Technic
##   beam, a printed minifig torso, a printed tile, a wheel and a window. The
##   first five tiles in Like this are each of its footprint and kind, as a
##   builder names them (the names are printed), a printed part's own plain
##   part first; the 2 x 4 brick's Plate 2 x 4 within its first 12 tiles; the
##   line over the tiles names the part they are like;
## * Like this follows the selection, as the bin's did: another part clicked
##   while it is shown lists that part's;
## * three actions: a right click on a 2 x 4 brick of a sub-model's step 2 in
##   the model, Replace…, a click on the 2 x 4 plate's tile swaps it where it
##   stood, in its colour, step and sub-model; one step to undo, and the list
##   still the brick's for the next try;
## * three selected, a click on the 2 x 4 tile's tile swaps all three, one
##   step to undo;
## * Replace… on a 2 x 2 brick's menu, nothing in hand and the Model page
##   shown where the parts were: the parts shown again on Like this for it and
##   nothing swapped by the menu, then a single click on the 2 x 2 plate's
##   tile swaps it, one step to undo. It swapped at once for the last part
##   held (fullwalk). And "/" (Search the parts) from the Model page brings
##   the parts back with their search box typed into;
## Laid out for a finger (the phone and tablet scripts, or --phone): Replace…
## on the part's sheet is a fingertip (Phone.TARGET points) and brings the
## parts sheet out on Like this, nothing swapped, and a tap on a tile swaps
## the selection, the sheet still open; another part selected, the list is
## its. Pictures go to shots/likethis/.
extends SceneTree

## [the part, what it is, what the first five tiles' names say: its
## footprint and kind as a builder names them]. Read with a size's "×" as
## " x " (PartWords writes "Brick 2×4" since 9cead6c29).
const TEN: Array = [
	["3001", "a 2 x 4 brick", "^brick 2 x 4(?! x)\\b"],
	["3023b", "a 1 x 2 plate", "^plate 1 x 2(?! x)\\b"],
	["3068b", "a 2 x 2 tile", "^tile 2 x 2( with| without|$)"],
	# LDraw's "Slope Brick 45 2 x 2" is "Slope 45 2×2" in the app since
	# PartWords (9cead6c29); the five listed are the same parts as on 12-05.
	["3039", "a 45 degree slope, 2 x 2", "^slope (brick )?45 2 x 2\\b"],
	["6141", "a 1 x 1 round plate", "^plate 1 x 1 round\\b"],
	["32523", "a Technic beam 3", "^technic beam (1 x )?3\\b"],
	["973pc8", "a printed minifig torso", "^minifig torso\\b"],
	["3069bpc1", "a printed 1 x 2 tile", "^tile 1 x 2( with| without|$)"],
	["55981", "a 14 x 18 wheel", "^wheel rim 14 x 18\\b"],
	["60592", "a 1 x 2 x 2 window", "^window 1 x 2\\b"],
]
const BRICK := "3001"
## Brick 2 x 2 and Plate 2 x 2: what Replace… swaps.
const BRICK2 := "3003"
const PLATE2 := "3022"
## Plate 2 x 4 and Tile 2 x 4: what a 2 x 4 brick is swapped for.
const PLATE := "3020"
const TILE := "87079"
## A 1 x 2 plate, clicked while Like this shows the 2 x 4 brick's.
const PLATE12 := "3023b"
const RED := 4
## The place's name, as the browser says it: written out, so the probe runs on
## a browser without it and fails there.
const LIKE := "Like this"
const PATH := "Wall#1"
const STEP := 2

var _failures: int = 0
var _main: Node
var _bin: PartsBin
var _dock: PartsDock
var _builder: Builder
var _world: BrickWorld
var _library: PartLibrary
var _camera: CadCamera
var _verbs: EditVerbs
var _phone: bool = false
var _tag: String = ""
var _acts: int = 0
var _autosave: PackedByteArray = PackedByteArray()
var _had_autosave: bool = false


func _initialize() -> void:
	_run()


## "phone" or "tablet" for a script that is this one in another window
## (likethis_phone_probe, likethis_tablet_probe); "" here.
func _finger() -> String:
	return ""


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	ShellPrefs.kept_by_a_check = _own_data_folder()
	_phone = _finger() != "" or OS.get_cmdline_user_args().has("--phone")
	if _phone:
		# The layout for a finger, as a phone's or a tablet's browser gets it.
		Phone._on = 1
		Phone._wide = _finger() == "tablet"
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_had_autosave = FileAccess.file_exists(ModelStore.autosave())
	if _had_autosave:
		_autosave = FileAccess.get_file_as_bytes(ModelStore.autosave())
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _until(func() -> bool:
		var bin: PartsBin = _main.get("_bin")
		return bin != null and int(bin.get("_offerable")) > 0, 1200)
	await _frames(60)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_bin = _main.get("_bin")
	_dock = _main.call("parts_dock") as PartsDock
	_builder = _main.get("_builder")
	_world = _main.get("_world")
	_library = _main.get("_library")
	_camera = _main.get("_camera")
	_verbs = _main.get("_verbs")
	var size: Vector2i = DisplayServer.window_get_size()
	_tag = "%dx%d%s" % [size.x, size.y, ("_" + (_finger() if _finger() != "" else "phone")) if _phone else ""]
	print("  the app in a %s window%s" % [_tag, ", laid out for a finger" if _phone else ""])
	_check("the parts browser is made (%s)" % (_dock.get_class() if _dock != null else "none"), _dock != null)
	if _dock == null:
		quit(1)
		return

	if _phone:
		await _by_finger()
	else:
		await _ten()
		await _follows()
		await _swap()
		await _replace_menu()
	_put_back_autosave()
	print("")
	print("likethis probe: Like this lists a part's footprint and kind, and swaps from it"
		if _failures == 0 else "likethis probe: %d FAILED" % _failures)
	quit(1 if _failures else 0)


## Ten parts across kinds, each put down and Replace… chosen on its menu.
func _ten() -> void:
	print("")
	print("  ten parts across kinds, each put down, Replace… on its menu")
	var within: int = 0
	for n: int in TEN.size():
		var part: String = TEN[n][0]
		await _fresh()
		var id: int = _put(part, RED, Transform3D(Basis.IDENTITY, Vector3(0.0, 24.0, 0.0)))
		await _look_at(_box_of(id))
		var asked: int = Time.get_ticks_msec()
		var shown: bool = await _replace_on(id)
		if n == 0:
			_check("Replace… on its menu shows Like this in the parts (%s, %s)" % [
				_dock.get("_place"), "in sight" if _dock.is_visible_in_tree() else "out of sight"], shown)
		var listed: bool = shown and await _listed_for(part)
		var took: int = Time.get_ticks_msec() - asked
		var first: PackedStringArray = _dock.first_found(5)
		var wanted := RegEx.create_from_string(TEN[n][2])
		var said := PackedStringArray()
		# The first five of its footprint and kind, or every one the list has
		# where it has fewer tiles of them than five: the browser folds a
		# part's versions into its tile (a rim with its tyre in the bare
		# rim's, "+1"), so 55981's five of 12-05, three rims and two of them
		# with tyres, are three tiles, and the fourth and fifth are the
		# nearest sizes. None of its own may come after one that is not.
		var of_it: int = 0
		for each: String in _dock.first_found(_dock.listed_count()):
			if wanted.search(_as_written(_judged(each))) != null:
				of_it += 1
		var all: bool = listed and first.size() == 5
		for at: int in first.size():
			var each: String = first[at]
			var judged: String = _judged(each)
			said.append("%s %s%s" % [each, _named(each), "" if judged == _named(each)
				else "  (built on %s)" % judged])
			if at < mini(of_it, 5):
				all = all and wanted.search(_as_written(judged)) != null
		said.append("(%d tiles of its footprint and kind in all %d)" % [of_it, _dock.listed_count()])
		var plain: PartLibrary.PartInfo = _library.parts[part].folds_under()
		if plain != null:
			all = all and not first.is_empty() and first[0] == plain.id
		if all:
			within += 1
		print("  %s  %-8s %s (%d ms):" % ["ok  " if all else "FAIL", part, TEN[n][1], took])
		print("          %s" % "\n          ".join(said))
		if n == 0:
			var line: String = _line()
			_check("...the line over the tiles names what they are like: \"%s\"" % line,
				_as_written(line).contains("brick 2 x 4"))
			# The swaps made most are brick, plate and tile of one footprint:
			# the plate in the first two rows, not after the rare moulds.
			var twelve: PackedStringArray = _dock.first_found(12)
			var rows := PackedStringArray()
			for at: int in twelve.size():
				rows.append("%2d %s %s" % [at + 1, twelve[at], _named(twelve[at])])
			print("        its first 12 tiles:\n          %s" % "\n          ".join(rows))
			_check("...Plate 2 x 4 (%s) within its first 12 tiles (%d)" % [PLATE, twelve.find(PLATE) + 1],
				twelve.has(PLATE))
			await _shot("brick_2x4")
	_failures += TEN.size() - within
	print("  %d of %d with their first five of their footprint and kind" % [within, TEN.size()])
	_builder.clear_selection()
	await _frames(4)


## Like this shown for a 2 x 4 brick, a 1 x 2 plate beside it clicked: the
## list is the plate's. The bin's followed the selection (PartsBin.show_counts)
## and a click on a tile swaps what is selected now, so a list left on the
## brick offered parts like the brick in the plate's place.
func _follows() -> void:
	print("")
	print("  Like this shown for a 2 x 4 brick; a 1 x 2 plate beside it clicked")
	await _fresh()
	var brick: int = _put(BRICK, RED, Transform3D(Basis.IDENTITY, Vector3(-60.0, 24.0, 0.0)))
	var plate: int = _put(PLATE12, RED, Transform3D(Basis.IDENTITY, Vector3(60.0, 8.0, 0.0)))
	await _look_at(AABB(Vector3(-110, 0, -30), Vector3(200, 30, 60)))
	var shown: bool = await _replace_on(brick) and await _listed_for(BRICK)
	_check("Replace… on the brick lists its (%s first)" % ", ".join(_dock.first_found(2)), shown)
	_acts = 0
	await _click(_camera.unproject_position(_world.get_brick(plate).transform.origin + Vector3(0.0, -2.0, 0.0)))
	_check("one click selects the plate (%s)" % [_builder.selection.keys()],
		_builder.selection.size() == 1 and _builder.selection.has(plate))
	var followed: bool = await _listed_for(PLATE12, 300)
	_check("...and Like this is the plate's now (%s first; the line \"%s\")" % [
		", ".join(_dock.first_found(3)), _line()], followed and _as_written(_line()).contains("plate 1 x 2"))
	await _shot("followed")
	# Fits, beside it in the browser, lists what fits the selection the same
	# way, and was left on the part it was chosen for the same way.
	var fits: Button = _dock.controls_by_name().get("parts_place_fits")
	if fits != null:
		await _click(fits.get_global_rect().get_center())
	await _until(func() -> bool:
		return str(_dock.get("_place")) == "Fits" and not _dock.first_found(1).is_empty(), 300)
	var for_plate: PackedStringArray = _dock.first_found(12)
	await _click(_camera.unproject_position(_world.get_brick(brick).transform.origin + Vector3(0.0, -2.0, 0.0)))
	var moved: bool = await _until(func() -> bool:
		return _dock.first_found(12) != for_plate and not _dock.first_found(1).is_empty(), 300)
	_check("Fits chosen, then the brick clicked: what fits the brick (%s; the plate's %s)" % [
		", ".join(_dock.first_found(4)), ", ".join(for_plate.slice(0, 4))], fits != null
		and _builder.selection.has(brick) and not for_plate.is_empty() and moved)


## A right click on a part, Replace…, a click on a tile swaps.
func _swap() -> void:
	print("")
	print("  three actions: a right click on a 2 x 4 brick, Replace…, a click on the plate's tile")
	await _fresh()
	# Three bricks a stud apart on the studs (a 2 x 4 is 80 LDU along x and
	# 40 across, so its middle is on a stud's edge), the middle one
	# a sub-model's, since a click on a sub-model's part selects the whole of
	# it; all three in step 2.
	var bricks: Array[int] = []
	for x: float in [-100.0, 0.0, 100.0]:
		var brick: int = _put(BRICK, RED, Transform3D(Basis.IDENTITY, Vector3(x, 24.0, 0.0)))
		if x == 0.0:
			# On the builder, not Builder: the class's own set_path is the
			# script's resource path.
			_builder.set_path(_world.get_brick(brick), PATH)
		_world.get_brick(brick).step = STEP
		bricks.append(brick)
	await _look_at(AABB(Vector3(-150, 0, -30), Vector3(300, 30, 80)))
	var middle: BrickWorld.Brick = _world.get_brick(bricks[1])
	var was: Transform3D = middle.transform
	var bottom: float = _bottom(middle)
	_acts = 0
	# A sub-model's part clicked is the sub-assembly whole, whose menu has no
	# Replace… (Commands.CONTEXT's "group"): Replace…'s key, Alt+R, as Edit
	# has it.
	await _click(_camera.unproject_position(was.origin + Vector3(0.0, -2.0, 0.0)))
	_check("one click selects the middle brick (%s)" % [_builder.selection.keys()],
		_builder.selection.size() == 1 and _builder.selection.has(bricks[1]))
	await _key(KEY_R, false, true)
	_acts += 1
	await create_timer(SideDock.SLIDE_SECONDS * 2.0).timeout
	var shown: bool = str(_dock.get("_place")) == LIKE and _dock.is_visible_in_tree() \
		and await _listed_for(BRICK)
	_check("Alt+R, Replace…, lists its like in the parts (%s, %s first)" % [_dock.get("_place"),
		", ".join(_dock.first_found(2))], shown)
	await _shot("like_this")
	var tile: Control = await _tile_of(PLATE)
	_check("Like this lists the 2 x 4 plate for it (%s)" % ", ".join(_dock.first_found(12)),
		tile != null)
	if tile == null:
		return
	var depth: int = _builder.history_depth()
	await _click(tile.get_global_rect().get_center())
	await _frames(10)
	var made: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == PLATE:
			made = brick
	var where: bool = made != null and Vector2(made.transform.origin.x, made.transform.origin.z) \
		.distance_to(Vector2(was.origin.x, was.origin.z)) < 0.5 and absf(_bottom(made) - bottom) < 0.5 \
		and made.transform.basis.is_equal_approx(was.basis)
	_check("three actions (%d): the brick is a 2 x 4 plate where it stood, on what it stood on (%s)"
		% [_acts, made.transform.origin if made != null else "none"], _acts == 3 and where)
	_check("...in its colour (%d), its step (%d) and its sub-model (%s)" % [
		made.color_code if made != null else -1, made.step if made != null else -1,
		Assemblies.path_of(made) if made != null else ""], made != null and made.color_code == RED
		and made.step == STEP and Assemblies.path_of(made) == PATH)
	_check("...the other two as they were (%d 2 x 4 bricks)" % _count(BRICK), _count(BRICK) == 2)
	_check("one step to undo (%d)" % (_builder.history_depth() - depth),
		_builder.history_depth() == depth + 1)
	await _frames(20)
	_check("the list still the brick's, for the next try (%s first)" % ", ".join(_dock.first_found(2)),
		str(_dock.get("_place")) == LIKE and _dock.first_found(1) == PackedStringArray([BRICK]))
	await _look_at(AABB(Vector3(-150, 0, -30), Vector3(300, 30, 80)))
	await _shot("swapped")
	await _key(KEY_Z, true)
	await _frames(6)
	var back: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == BRICK and brick.transform.origin.distance_to(was.origin) < 0.5:
			back = brick
	_check("Ctrl+Z puts the brick back, in its colour, step and sub-model (%d bricks, %d plates)"
		% [_count(BRICK), _count(PLATE)], back != null and _count(BRICK) == 3 and _count(PLATE) == 0
		and back.color_code == RED and back.step == STEP and Assemblies.path_of(back) == PATH)

	print("")
	print("  the three selected, a click on the tile's tile")
	_builder.clear_selection()
	for brick: BrickWorld.Brick in _world.bricks():
		_builder.select_brick(brick.id, true)
	await _frames(6)
	tile = await _tile_of(TILE)
	if tile == null:
		_check("Like this lists the 2 x 4 tile (%s)" % ", ".join(_dock.first_found(20)), false)
		return
	depth = _builder.history_depth()
	_acts = 0
	await _click(tile.get_global_rect().get_center())
	await _frames(10)
	var kept: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		var path: String = PATH if absf(brick.transform.origin.x) < 0.5 else ""
		if brick.part_id == TILE and brick.color_code == RED and brick.step == STEP \
				and Assemblies.path_of(brick) == path:
			kept += 1
	_check("one action (%d): all three are 2 x 4 tiles, in red, step %d, the middle one in %s (%d of 3)"
		% [_acts, STEP, PATH, kept], _acts == 1 and kept == 3 and _count(BRICK) == 0)
	_check("one step to undo (%d)" % (_builder.history_depth() - depth),
		_builder.history_depth() == depth + 1)
	await _key(KEY_Z, true)
	await _frames(6)
	_check("Ctrl+Z puts the three bricks back (%d)" % _count(BRICK), _count(BRICK) == 3)


## Replace… on a part's menu, with nothing in hand (the menu is there only at
## rest: a right click lets go of what is held) and the Model page shown where
## the parts were: the parts shown again on Like this for the part, nothing
## swapped by the menu, and a single click on a tile swaps it, three actions in
## all. It swapped at once for the last part held, here the 2 x 4 tile the
## swap before took, under the words "Replace with the part in hand"
## (fullwalk).
func _replace_menu() -> void:
	print("")
	print("  Replace… on a 2 x 2 brick's menu, nothing in hand, the Model page shown; a click on the 2 x 2 plate")
	await _fresh()
	var left: Control = (_main.get("_frame") as Node).get("left") if _main.get("_frame") != null else null
	var model_tab: Button = (left.get("tabs") as Dictionary).get("Model") if left != null else null
	if model_tab != null:
		await _click(model_tab.get_global_rect().get_center())
		await _frames(10)
	_check("the Model page shown, the parts out of sight (%s)" % (
		"in sight" if _dock.is_visible_in_tree() else "out of sight"), model_tab != null
		and not _dock.is_visible_in_tree())
	var brick: int = _put(BRICK2, RED, Transform3D(Basis.IDENTITY, Vector3(0.0, 24.0, 0.0)))
	await _look_at(AABB(Vector3(-40, 0, -40), Vector3(80, 30, 80)))
	var was: Transform3D = _world.get_brick(brick).transform
	var held: String = _builder.held_part
	var depth: int = _builder.history_depth()
	_acts = 0
	var shown: bool = await _replace_on(brick)
	await _listed_for(BRICK2)
	await _frames(6)
	await _shot("replace_menu")
	var now: BrickWorld.Brick = _world.get_brick(brick)
	_check("...nothing swapped by the menu (%s, %d steps; the last part held %s)" % [
		now.part_id if now != null else "gone", _builder.history_depth() - depth, held],
		now != null and now.part_id == BRICK2 and _builder.history_depth() == depth)
	_check("...the parts shown again on Like this for it (%s, %s; %s first)" % [
		"in sight" if _dock.is_visible_in_tree() else "out of sight", _dock.get("_place"),
		", ".join(_dock.first_found(1))], shown and _dock.first_found(1) == PackedStringArray([BRICK2]))
	var line: String = _line()
	_check("...its line says a click swaps: \"%s\"" % line, line.contains("a click swaps the selection"))
	var tile: Control = await _tile_of(PLATE2)
	_check("Like this lists the 2 x 2 plate (%s)" % ", ".join(_dock.first_found(12)), tile != null)
	if tile == null:
		return
	await _click(tile.get_global_rect().get_center())
	await _frames(10)
	var made: BrickWorld.Brick = null
	for each: BrickWorld.Brick in _world.bricks():
		if each.part_id == PLATE2:
			made = each
	var where: bool = made != null and Vector2(made.transform.origin.x, made.transform.origin.z) \
		.distance_to(Vector2(was.origin.x, was.origin.z)) < 0.5 and made.color_code == RED
	_check("three actions (%d): a click on its tile makes it a red 2 x 2 plate where it stood (%d plates, %d bricks)"
		% [_acts, _count(PLATE2), _count(BRICK2)], _acts == 3 and where and _count(PLATE2) == 1
		and _count(BRICK2) == 0)
	_check("one step to undo (%d)" % (_builder.history_depth() - depth), _builder.history_depth() == depth + 1)
	await _shot("replace_swapped")
	await _key(KEY_Z, true)
	await _frames(6)
	_check("Ctrl+Z puts the 2 x 2 brick back (%d bricks, %d plates)" % [_count(BRICK2), _count(PLATE2)],
		_count(BRICK2) == 1 and _count(PLATE2) == 0)
	# The parts' search the same: "/" (Search the parts) with the Model page
	# shown opened the column on the Model page, the box it typed into out of
	# sight.
	if model_tab != null:
		await _click(model_tab.get_global_rect().get_center())
		await _frames(10)
	await _key(KEY_SLASH)
	await _frames(6)
	var focus: Control = root.gui_get_focus_owner()
	_check("\"/\" from the Model page: the parts in sight, their search typed into (%s, %s)" % [
		"in sight" if _dock.is_visible_in_tree() else "out of sight", focus.name if focus != null else "nothing"],
		_dock.is_visible_in_tree() and focus != null and _dock.is_ancestor_of(focus) and focus.is_visible_in_tree())


## Laid out for a finger: Replace… on the part's sheet (a hold opens it), the
## parts sheet put away: the parts sheet out on Like this for it, a fingertip
## row, nothing swapped by it, and a tap on a tile swaps, the sheet still open
## for the next; another part selected, the list is its.
func _by_finger() -> void:
	var phone: PhoneShell = _main.get("_phone")
	_check("the layout for a finger is made", phone != null)
	if phone == null:
		return
	var sheet: PhoneShell.Sheet = phone.get("_parts")
	print("")
	print("  Replace… on a 2 x 4 brick's sheet, the parts sheet put away; a tap on the 2 x 4 plate")
	await _fresh()
	var brick: int = _put(BRICK, RED, Transform3D(Basis.IDENTITY, Vector3(0.0, 24.0, 0.0)))
	_builder.select_brick(brick, false)
	await _frames(4)
	var depth: int = _builder.history_depth()
	_acts = 0
	var row: Button = await _replace_row(phone, "Brick 2×4")
	var finger: float = Phone.px(root, Phone.TARGET)
	_check("its sheet has Replace…, a fingertip (\"%s\", %s, %.0f wanted)" % [row.text if row != null
		else "none", row.size if row != null else Vector2.ZERO, finger], row != null
		and row.text == "Replace…" and row.size.y >= finger - 0.5)
	if row == null:
		return
	await _tap(row.get_global_rect().get_center())
	await create_timer(1.0).timeout
	var listed: bool = await _listed_for(BRICK)
	await _frames(10)
	await _shot("phone_like_this")
	var now: BrickWorld.Brick = _world.get_brick(brick)
	_check("...nothing swapped by the row (%s, %d steps)" % [now.part_id if now != null else "gone",
		_builder.history_depth() - depth], now != null and now.part_id == BRICK
		and _builder.history_depth() == depth)
	_check("...the parts sheet out on Like this for it (%s, %s; %s first)" % [sheet.state,
		_dock.get("_place"), ", ".join(_dock.first_found(1))], sheet.is_open() and listed
		and _dock.is_visible_in_tree())
	var line: String = _line()
	_check("...its line says a tap swaps: \"%s\"" % line, line.contains("a tap swaps the selection"))
	var tile: Control = await _tile_of(PLATE)
	_check("Like this lists the 2 x 4 plate (%s)" % ", ".join(_dock.first_found(12)), tile != null)
	if tile == null:
		return
	await _tap(tile.get_global_rect().get_center())
	await _frames(10)
	_check("two taps (%d): a tap on its tile swaps the brick for it (%d plates, %d bricks), one step to undo"
		% [_acts, _count(PLATE), _count(BRICK)], _acts == 2 and _count(PLATE) == 1
		and _count(BRICK) == 0 and _builder.history_depth() == depth + 1)
	_check("...the sheet still open for the next (%s)" % sheet.state, sheet.is_open())
	await _shot("phone_swapped")

	# The sheet open on Like this, a 2 x 2 brick selected: its list, and a
	# tap swaps it.
	print("")
	print("  the sheet still on Like this, a 2 x 2 brick selected; a tap on the 2 x 2 plate")
	var two: int = _put(BRICK2, RED, Transform3D(Basis.IDENTITY, Vector3(120.0, 24.0, 0.0)))
	_builder.clear_selection()
	_builder.select_brick(two, false)
	depth = _builder.history_depth()
	var followed: bool = await _listed_for(BRICK2, 300)
	_check("...Like this is the 2 x 2 brick's now (%s first)" % ", ".join(_dock.first_found(3)), followed)
	tile = await _tile_of(PLATE2)
	_check("Like this lists the 2 x 2 plate (%s)" % ", ".join(_dock.first_found(12)), tile != null)
	if tile == null:
		return
	_acts = 0
	await _tap(tile.get_global_rect().get_center())
	await _frames(10)
	_check("one tap (%d): it is a 2 x 2 plate (%d plates, %d bricks), one step to undo"
		% [_acts, _count(PLATE2), _count(BRICK2)], _acts == 1 and _count(PLATE2) == 1
		and _count(BRICK2) == 0 and _builder.history_depth() == depth + 1)
	await _shot("phone_replace_swapped")


# -- Replace… and Like this, as a person reaches them ----------------------------


## A right click on [param brick] where it is drawn and Replace… on the menu
## it opens: two actions. Whether the parts browser then shows Like this, in
## sight.
func _replace_on(brick: int) -> bool:
	var at: Vector3 = _world.get_brick(brick).transform.origin + Vector3(0.0, -2.0, 0.0)
	var menu: PopupMenu = await _right_click(_camera.unproject_position(at))
	var shell: Shell = _main.get("_shell")
	var row: int = shell.item_index(menu, "replace") if menu != null else -1
	if row == -1 or menu.get_item_text(row) != "Replace…":
		_check("a right click on it: its menu, with Replace… (\"%s\")" % (menu.get_item_text(row)
			if row != -1 else "none"), false)
		return false
	menu.id_pressed.emit(menu.get_item_id(row))
	menu.hide()
	_acts += 1
	await create_timer(SideDock.SLIDE_SECONDS * 2.0).timeout
	await _frames(6)
	return str(_dock.get("_place")) == LIKE and _dock.is_visible_in_tree()


## The phone's sheet for the selected part (a hold on it opens it) and its
## Replace… row.
func _replace_row(phone: PhoneShell, title: String) -> Button:
	phone.open_context(title)
	await create_timer(1.0).timeout
	await _frames(10)
	return (phone.get("_context") as Node).find_child("row_replace", true, false)


## Whether Like this lists [param part]'s like, itself (or the plain part a
## print folds under) first, within [param most] frames.
func _listed_for(part: String, most: int = 600) -> bool:
	var plain: PartLibrary.PartInfo = _library.parts[part].folds_under()
	var first: String = plain.id if plain != null else part
	return await _until(func() -> bool:
		return str(_dock.get("_place")) == LIKE and not bool(_bin.get("_like_waiting")) \
			and _dock.first_found(1) == PackedStringArray([first]), most)


## The line over the browser's tiles.
func _line() -> String:
	var status: Label = _dock.get("_status")
	return status.text if status != null else ""


## [param words] as the TEN's patterns read a name: lower case, a size's "×"
## as " x " ("Brick 2×4" is "brick 2 x 4").
func _as_written(words: String) -> String:
	return words.to_lower().replace("×", " x ")


# -- the window, as a person uses it --------------------------------------------


func _click(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _as_event(at)
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await _frames(3)
	await _press(at, false)
	_acts += 1


func _press(at: Vector2, double: bool) -> void:
	var whole: Vector2 = _as_event(at).floor()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.double_click = double and down
		event.position = whole
		event.global_position = whole
		Input.parse_input_event(event)
		await _frames(2)


## A right click where it is, and the part's menu it opened (null: none).
func _right_click(at: Vector2) -> PopupMenu:
	var motion := InputEventMouseMotion.new()
	motion.position = _as_event(at)
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await _frames(3)
	var whole: Vector2 = _as_event(at).floor()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = down
		event.position = whole
		event.global_position = whole
		Input.parse_input_event(event)
		await _frames(3)
	_acts += 1
	await _frames(10)
	var menu: PopupMenu = (_main.get("_shell") as Shell).context
	return menu if menu != null and menu.visible else null


## A finger down and up where it is.
func _tap(at: Vector2) -> void:
	var whole: Vector2 = _as_event(at).floor()
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.pressed = down
		touch.position = whole
		Input.parse_input_event(touch)
		await _frames(3)
	_acts += 1


func _key(code: Key, command: bool = false, alt: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		event.alt_pressed = alt
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


# -- what the browser and the model hold ----------------------------------------


func _named(part: String) -> String:
	var info: PartLibrary.PartInfo = _library.parts.get(part)
	return PartWords.english(info.name) if info != null else part


## The name a tile is judged by: an assembly LDraw draws whole is the part it
## is built on, as the list has it beside that part: its name is often its
## tyre's or its glass's (51377c01, a 14 x 18 rim with a tyre, is "Wheel
## Centre Large Wide 8 Spokes with Tyre ...").
func _judged(part: String) -> String:
	var info: PartLibrary.PartInfo = _library.parts.get(part)
	if info == null or info.whole_of.is_empty():
		return _named(part)
	return _named(info.whole_of)


## The tile of [param part] in the parts browser, scrolled into sight as a
## finger or the wheel scrolls it (PartsDock.show_part); null when it is not
## listed.
func _tile_of(part: String) -> Control:
	if _dock.show_part(part) == null:
		return null
	await _frames(6)
	return _dock.show_part(part)


## The underside of a brick's box, where it stands.
func _bottom(brick: BrickWorld.Brick) -> float:
	var info: PartLibrary.PartInfo = _library.parts[brick.part_id]
	return (brick.transform * info.bounds).position.y


func _box_of(brick: int) -> AABB:
	var one: BrickWorld.Brick = _world.get_brick(brick)
	return (one.transform * (_library.parts[one.part_id] as PartLibrary.PartInfo).bounds).grow(10.0)


## An empty model, the Select tool, nothing in hand.
func _fresh() -> void:
	await _key(KEY_ESCAPE)
	_main.call("clear_model")
	await _frames(6)
	_builder.forget_history()
	_builder.clear_selection()
	if _verbs.mode != "select":
		_verbs.set_mode("select")
	await _frames(4)


func _put(part: String, colour: int, at: Transform3D) -> int:
	var id: int = _world.add_brick(part, colour, at)
	_builder.register(id, part, at)
	return id


func _count(part: String) -> int:
	var out: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part:
			out += 1
	return out


func _look_at(box: AABB) -> void:
	_camera.frame(box, 1.0)
	_camera.look_from(Vector3(0.35, 0.6, 0.75).normalized())
	await create_timer(1.5).timeout
	await _frames(10)


func _until(done: Callable, most: int = 600) -> bool:
	for _n: int in most:
		if done.call():
			return true
		await process_frame
	return bool(done.call())


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(10)
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path("res://shots/likethis/%s_%s.png" % [name, _tag])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


## Whether user:// is this run's own (probe.sh's XDG_DATA_HOME), never the
## person's.
func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _put_back_autosave() -> void:
	if _had_autosave:
		var file: FileAccess = FileAccess.open(ModelStore.autosave(), FileAccess.WRITE)
		if file != null:
			file.store_buffer(_autosave)
			file.close()
	elif FileAccess.file_exists(ModelStore.autosave()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ModelStore.autosave()))
