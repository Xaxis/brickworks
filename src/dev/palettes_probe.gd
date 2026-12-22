## A palette of the person's own, kept for every model (docs/APP_UX6.md, palettes),
## made and used in the parts browser under the studio's frame (PartsDock), where
## a person meets it: the old bin that had them first is out of sight there.
##
##   godot --path . --resolution 1280x720 --script src/dev/palettes_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh palettes_probe -- --pictures=DIR
##   PROBE_SIZE=1280x720 tools/probe.sh palettes_probe
##   PROBE_SIZE=390x844 tools/probe.sh palettes_probe -- --phone --pictures=DIR
##
## The app opened as a person opens it, the parts column out, everything done
## through the window: a press on a chip, a tile, a menu's row, keys typed.
##
## * The browser has Palettes beside Favourites. Chosen, it says there are none
##   yet; New palette, "Castle" typed over its name; twelve parts selected in
##   the model, Add, "The selected parts, each in its colour": twelve tiles,
##   each part in its own colour; four parts of a gatepost selected, Add, "The
##   selection, as one sub-assembly", "Gatepost" typed: a thirteenth tile, the
##   sub-assembly drawn whole; pictures dark and light with Castle open;
## * kept: in the file as it is written, and read by the app started again
##   (a second run of this probe, on the same data folder);
## * another model, in a window started afresh: Palettes, then Castle, two
##   presses, shows the twelve and the gatepost; a part from it is taken in
##   hand in its colour, and the gatepost held whole and put down whole, each
##   part where it stood beside the others to 0.01 LDU, as one assembly called
##   Gatepost, one undo taking it all back;
## * Favourites unchanged: the two parts kept there before, Favourites listing
##   them, and a right-click still keeping a part there, in a palette too;
## * take out, rename, delete: a part chosen and More, Take the one chosen out;
##   Delete on a tile's keys; the palette renamed by typing over its name; a
##   palette made by Find a command's New parts palette, deleted by More,
##   Delete this palette, asked first; Keep the selection in a palette;
## * two windows: another window's palette and entry kept beside this one's
##   next change; an older copy stored over this one's (the web's tabs copy
##   each other's writes a moment late) has this window's entry written back
##   within three seconds; what another window took out stays out;
## * a later build's tab beside this one (after an update): its own kind of
##   entry not shown here, and it, a word it put on the palette and one on a
##   part, all kept through this window's rename; a damaged file kept beside
##   it before this window's next change writes over it.
## --phone: a phone's Parts sheet (390 x 844): Palettes in its strip or under
## More…, Castle's tile, its line and tiles inside the sheet, a part tapped
## taken in hand in its colour; dark and light.
extends SceneTree

## The twelve, each part in its colour.
const PARTS: Array = [["3001", 4], ["3003", 1], ["3004", 14], ["3010", 15], ["3020", 2],
	["3022", 71], ["3023b", 72], ["3024", 0], ["3039", 4], ["3068b", 15], ["3069b", 1], ["4070", 14]]
## The gatepost: two 2 x 2 bricks, a plate and a tile, stacked.
const POST: Array = [["3003", 71, Vector3(400, 24, 400)], ["3003", 71, Vector3(400, 48, 400)],
	["3022", 72, Vector3(400, 56, 400)], ["3068b", 15, Vector3(400, 64, 400)]]
## Add's rows and More's, as the browser numbers them (PartsDock).
const ADD_HELD := 0
const ADD_PARTS := 1
const ADD_ASSEMBLY := 2
const MORE_TAKE_OUT := 0
const MORE_DELETE := 2
const SHELF_FILE := "user://palettes_probe_shelf.cfg"
const PALETTES_FILE := "user://palettes_probe.cfg"

var _failures: int = 0
var _main: Node
var _dock: PartsDock
var _tag: String = ""
var _pictures: String = ""
var _phone: bool = false
var _autosave: PackedByteArray = PackedByteArray()
var _had_autosave: bool = false
var _said: Array[String] = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	ShellPrefs.kept_by_a_check = _own_data_folder()
	PartShelf.file = SHELF_FILE
	PartShelf.keeps = true
	PartShelf.palettes_file = PALETTES_FILE
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	_phone = OS.get_cmdline_user_args().has("--phone")
	await process_frame
	if OS.get_cmdline_user_args().has("--after-restart"):
		_after_restart()
		return
	if DisplayServer.get_name() == "headless":
		print("  palettes probe: needs a window")
		quit(1)
		return
	if _pictures.is_empty():
		_pictures = ProjectSettings.globalize_path("res://shots/palettes")
	PartShelf.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PALETTES_FILE))
	PartShelf.forget_palettes()
	_had_autosave = FileAccess.file_exists(ModelStore.autosave())
	if _had_autosave:
		_autosave = FileAccess.get_file_as_bytes(ModelStore.autosave())
	if _phone:
		await _phone_walk()
		_finish()
		return
	await _open_app()
	var size: Vector2i = DisplayServer.window_get_size()
	_tag = "%dx%d" % [size.x, size.y]
	print("  the parts browser under the studio's frame, a %s window" % _tag)
	_check("the parts finder is the browser, in sight (%s)" % [_dock.get_global_rect()],
		_main.call("parts_finder") == _dock and _dock.is_visible_in_tree())

	var favourites: PackedStringArray = await _favourites_first()
	var chip: Button = _named("palettes")
	_check("the browser has Palettes beside Favourites (%s)" % (chip.text if chip != null else "none"),
		chip != null and chip.is_visible_in_tree() and _beside_favourites(chip))
	if chip == null:
		_finish()
		return

	await _make_castle()
	await _kept()
	await _another_model()
	await _favourites_unchanged(favourites)
	await _take_out_rename_delete()
	await _two_windows()
	_finish()


func _finish() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PALETTES_FILE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PALETTES_FILE + ".unreadable"))
	PartShelf.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SHELF_FILE))
	_put_back_autosave()
	print("")
	print("palettes probe: a palette of parts and a sub-assembly, made in the parts browser, kept and taken to another model"
		if _failures == 0 else "palettes probe: %d FAILED" % _failures)
	quit(1 if _failures else 0)


func _open_app() -> void:
	Account.where = "user://probe_session.json"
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
	await SignInHelper.put_away_first_screen(_main)
	if not _phone and _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_store().keeps = false
	var verbs: EditVerbs = _main.get("_verbs")
	var said: Callable = verbs.say
	verbs.say = func(words: String) -> void:
		_said.append(words)
		said.call(words)
	var library: PartLibrary = _main.get("_library")
	for _n: int in 900:
		if library.search_ready() and not library.parts.is_empty():
			break
		await process_frame
	_dock = _main.call("parts_dock")
	if not _phone:
		# The parts column out, as its rail brings it (at 1280 the columns take turns).
		_main.call("_rail_chosen", "parts", "left")
	await _settle()


# -- the app's fields, read each time (tabs change them) ---------------------------

func _builder() -> Builder:
	return _main.get("_builder")


func _world() -> BrickWorld:
	return _main.get("_world")


func _store() -> ModelStore:
	return _main.get("_store")


func _camera() -> CadCamera:
	return _main.get("_camera")


# -- Favourites, before ---------------------------------------------------------


## Two parts kept in Favourites by a right-click each, as a person keeps them.
func _favourites_first() -> PackedStringArray:
	print("")
	print("  two parts kept in Favourites, by a right-click each")
	await _press(_named("parts_place_all"))
	for part: String in ["3001", "3004"]:
		await _search(part)
		var tile: Control = _dock.show_part(part)
		await _frames(4)
		if _check("%s listed and in sight" % part, tile != null):
			await _right_click(tile.get_global_rect().get_center())
	await _search("")
	var kept: PackedStringArray = PartShelf.favourites().duplicate()
	_check("Favourites holds them: %s" % [kept], kept == PackedStringArray(["3001", "3004"]))
	return kept


# -- a palette made ---------------------------------------------------------------


## Castle: twelve parts in their colours and a gatepost, from the model.
func _make_castle() -> void:
	print("")
	print("  a palette of twelve parts and a sub-assembly, named Castle")
	_main.clear_model()
	await _frames(10)
	await _press(_named("palettes"))
	_check("Palettes, chosen, says there are none yet (\"%s\")" % _status(),
		_rows().is_empty() and _status().begins_with("No palettes yet"))
	_check("...New palette on the line under the chips", _named("palette new").is_visible_in_tree())
	await _shot("palettes_none")
	await _press(_named("palette new"))
	var field: LineEdit = _named("palette name")
	_check("New palette opens one with its name chosen, to type over (\"%s\")" % field.text,
		field.has_focus() and field.get_selected_text() == field.text and not field.text.is_empty())
	await _type_keys("Castle")
	await _key(KEY_ENTER)
	var castle: Dictionary = _palette_named("Castle")
	_check("typed over and Return: it is called Castle (%s)" % [_names()], not castle.is_empty())
	_check("...open, its line: back, its name, Add and More, in sight",
		_dock.palette_open() == str(castle.get("id", "")) and (["palette back", "palette name", "palette add",
			"palette more"] as Array).all(func(name: String) -> bool: return _named(name).is_visible_in_tree()))

	for n: int in PARTS.size():
		_put(str(PARTS[n][0]), int(PARTS[n][1]), Vector3(-200 + (n % 4) * 100, 24, -200 + (n / 4) * 100))
	var post: Array[int] = []
	for one: Array in POST:
		post.append(_put(str(one[0]), int(one[1]), one[2]))
	_camera().frame(AABB(Vector3(-260, 0, -260), Vector3(720, 120, 720)))
	await _frames(20)
	_select(_world().bricks().filter(func(b: BrickWorld.Brick) -> bool:
		return not _store().scenery.has(b.id) and not post.has(b.id)).map(
			func(b: BrickWorld.Brick) -> int: return b.id))
	await _from_add(ADD_PARTS)
	castle = _palette_named("Castle")
	var pairs: Array = _pairs_of(castle)
	_check("Add, The selected parts, each in its colour: the twelve kept (%d) %s" % [pairs.size(), pairs],
		_same_pairs(pairs, PARTS))
	_check("...and said: \"%s\"" % _last_said(), _last_said().begins_with("Kept 12 parts in “Castle”"))
	var tiles: Array = _part_tiles()
	_check("...twelve tiles, each part in its own colour (%d) %s" % [tiles.size(), tiles],
		_same_pairs(tiles, PARTS))

	_select(post)
	await _from_add(ADD_ASSEMBLY)
	var asked: LineEdit = _named("name field")
	_check("Add, The selection, as one sub-assembly, asks its name (\"%s\" chosen)"
		% (asked.text if asked != null else "none"), asked != null and asked.is_visible_in_tree()
		and asked.has_focus())
	if asked != null:
		await _type_keys("Gatepost")
		await _key(KEY_ENTER)
	castle = _palette_named("Castle")
	var post_entry: Dictionary = _assembly_of(castle, "Gatepost")
	_check("typed Gatepost and Return: kept whole, %d parts (%d entries in Castle)" % [
		int(post_entry.get("count", 0)), (castle.get("entries", []) as Array).size()],
		int(post_entry.get("count", 0)) == 4 and (castle.get("entries", []) as Array).size() == 13)
	var cell: Control = await _in_sight("sub-assembly Gatepost")
	_check("...its tile in Castle beside the twelve, the sub-model mark at its corner",
		cell != null and _part_tiles().size() == 12 and (cell.get("star") as TextureRect).texture != null)
	_select([])
	await _pictures_drawn()
	(_dock.grid() as Control).call("reveal", 0)
	await _frames(6)
	await _shot("castle_dark")
	BwTheme.set_dark(self, false)
	await _settle()
	await _pictures_drawn()
	await _shot("castle_light")
	BwTheme.set_dark(self, true)
	await _settle()


# -- kept -------------------------------------------------------------------------


## In the file as written, and in the app started again on the same folder.
func _kept() -> void:
	print("")
	print("  Castle kept")
	var file := ConfigFile.new()
	var read: int = file.load(PALETTES_FILE)
	var listed: Array = file.get_value("palettes", "list", []) if read == OK else []
	var entries: int = (listed[0]["entries"] as Array).size() if listed.size() == 1 else 0
	_check("in the file as it is written: %d palette, %d entries" % [listed.size(), entries],
		listed.size() == 1 and str(listed[0]["name"]) == "Castle" and entries == 13)
	if not ShellPrefs.kept_by_a_check:
		_check("a data folder of this run's own to restart on (run by tools/probe.sh)", false)
		return
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/palettes_probe.gd",
		"--", "--after-restart"], output, true)
	for line: String in "\n".join(output).split("\n"):
		if line.begins_with("  ok") or line.begins_with("  FAIL"):
			print("  " + line)
	_check("the app started again has Castle as it was (exit %d)" % code, code == 0)


## The second run: the palette read by the app as it starts.
func _after_restart() -> void:
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(10)
	var castle: Dictionary = _palette_named("Castle")
	_check("Castle, %d entries" % (castle.get("entries", []) as Array).size(),
		(castle.get("entries", []) as Array).size() == 13)
	_check("...its twelve parts in their colours", _same_pairs(_pairs_of(castle), PARTS))
	_check("...and Gatepost, 4 parts", int(_assembly_of(castle, "Gatepost").get("count", 0)) == 4)
	_main.queue_free()
	await _frames(4)
	quit(_failures)


# -- another model ----------------------------------------------------------------


## A window started afresh on a new model: Castle opened in two presses, a part
## taken from it, the gatepost put down whole.
func _another_model() -> void:
	print("")
	print("  another model, in a window started afresh")
	var original: Array = _post_shape(_world().bricks().filter(func(b: BrickWorld.Brick) -> bool:
		return b.part_id in ["3003", "3022", "3068b"] and b.transform.origin.x > 300))
	_main.queue_free()
	await _frames(10)
	PartShelf.forget_palettes()
	await _open_app()
	_main.clear_model()
	await _frames(10)
	_camera().frame(AABB(Vector3(-200, 0, -200), Vector3(400, 120, 400)))
	await _frames(10)
	_check("a new model, nothing on it (%d parts)" % _count(), _count() == 0)
	var presses: int = 0
	await _press(_named("palettes"))
	presses += 1
	var row: Control = _named("palette Castle")
	_check("Palettes lists Castle as a tile (%s)" % [_rows()], row != null)
	await _pictures_drawn()
	await _shot("palettes_list")
	if row == null:
		return
	await _press(row)
	presses += 1
	var tiles: Array = _part_tiles()
	_check("%d presses open it: its twelve parts in their colours (%d) and Gatepost" % [presses, tiles.size()],
		presses == 2 and _same_pairs(tiles, PARTS) and _has_item("sub-assembly Gatepost"))
	await _pictures_drawn()
	await _shot("castle_in_another_model")

	var slope: Control = await _in_sight("palette part 3039/4")
	if slope != null:
		await _press(slope)
	_check("a part chosen from it is in hand in its own colour (%s in %d), its tile lit" % [
		_builder().held_part, _builder().held_color], _builder().held_part == "3039"
		and _builder().held_color == 4 and slope != null and (slope as Button).button_pressed)
	await _key(KEY_ESCAPE)

	var cell: Control = await _in_sight("sub-assembly Gatepost")
	if cell != null:
		await _press(cell)
	await _until(func() -> bool: return _builder().is_carrying(), 300)
	var colours: Dictionary = {}
	if _builder().is_carrying():
		for item: Dictionary in _builder().carrying.items:
			colours[int(item["color"])] = int(colours.get(int(item["color"]), 0)) + 1
	_check("Gatepost chosen is held whole: %d parts, colours %s" % [
		_builder().carrying.count() if _builder().is_carrying() else 0, colours],
		_builder().is_carrying() and _builder().carrying.count() == 4 and colours == {71: 2, 72: 1, 15: 1})
	var spot: Vector2 = await _somewhere_free()
	_check("...its ghost can go down on the baseplate", spot != Vector2.INF)
	await _click(spot)
	await _frames(6)
	var down: Array = _world().bricks().filter(func(b: BrickWorld.Brick) -> bool:
		return not _store().scenery.has(b.id))
	var shape: Array = _post_shape(down)
	_check("a click puts it down whole: %d parts, each where it stood beside the others to 0.01 LDU"
		% down.size(), down.size() == 4 and _same_shape(shape, original))
	var groups: Dictionary = {}
	for brick: BrickWorld.Brick in down:
		groups[brick.group] = true
	_check("...as one assembly called Gatepost (%s)" % [groups.keys()], groups.keys() == ["Gatepost"])
	await _shot("gatepost_down")
	await _key(KEY_Z, true)
	await _frames(6)
	_check("one undo takes it all back (%d parts)" % _count(), _count() == 0)
	_builder().empty_hand()
	await _frames(4)


# -- Favourites, after --------------------------------------------------------------


func _favourites_unchanged(before: PackedStringArray) -> void:
	print("")
	print("  Favourites unchanged")
	_check("it still holds the two kept before: %s" % [PartShelf.favourites()],
		PartShelf.favourites() == before)
	await _press(_named("parts_place_favourites"))
	var listed: PackedStringArray = _dock.first_found(10)
	_check("Favourites lists them, in their order: %s" % [listed], listed == before)
	await _open_castle()
	var tile: Control = await _in_sight("palette part 3010/15")
	if tile != null:
		await _right_click(tile.get_global_rect().get_center())
	tile = await _in_sight("palette part 3010/15")
	_check("a right-click on a palette's part keeps it in Favourites too (%s), its star shown" % [
		PartShelf.favourites()], PartShelf.favourites().has("3010") and tile != null
		and (tile.get("star") as TextureRect).texture != null)
	if tile != null:
		await _right_click(tile.get_global_rect().get_center())
	_check("...and a second takes it out again", PartShelf.favourites() == before)


# -- take out, rename, delete ---------------------------------------------------------


func _take_out_rename_delete() -> void:
	print("")
	print("  take out, rename and delete, by the line's menus, the keys and Find a command")
	await _open_castle()
	var tile: Control = await _in_sight("palette part 3069b/1")
	if tile != null:
		await _press(tile)
	await _key(KEY_ESCAPE)
	var more: MenuButton = _named("palette more")
	await _press(more)
	var rows: PopupMenu = more.get_popup()
	var at: int = rows.get_item_index(MORE_TAKE_OUT)
	_check("More opens, \"%s\" there for the part chosen" % rows.get_item_text(at),
		rows.visible and at >= 0 and not rows.is_item_disabled(at))
	rows.id_pressed.emit(MORE_TAKE_OUT)
	rows.hide()
	await _frames(10)
	_check("...taken out: Castle has %d entries, no 3069b in Blue, and its tile gone" % _entries("Castle"),
		_entries("Castle") == 12 and not _pairs_of(_palette_named("Castle")).has(["3069b", 1])
		and not _has_item("palette part 3069b/1"))
	_check("...and said: \"%s\"" % _last_said(), _last_said().begins_with("Took it out of “Castle”"))
	# Delete on a tile the keys are on.
	tile = await _in_sight("palette part 4070/14")
	if tile != null:
		(tile as Control).grab_focus()
		await _frames(2)
		await _key(KEY_DELETE)
	_check("Delete on a tile the keys are on takes it out: %d entries, no 4070 in Yellow" % _entries("Castle"),
		_entries("Castle") == 11 and not _pairs_of(_palette_named("Castle")).has(["4070", 14]))
	# Put back by Add, The part in hand.
	var library: PartLibrary = _main.get("_library")
	for pair: Array in [["3069b", 1], ["4070", 14]]:
		_dock.choose_colour(int(pair[1]))
		_builder().held_part = str(pair[0])
		await _frames(4)
		await _from_add(ADD_HELD)
	_builder().empty_hand()
	_check("Add, The part in hand, puts both back in their colours (%d entries)" % _entries("Castle"),
		_entries("Castle") == 13 and _same_pairs(_pairs_of(_palette_named("Castle")), PARTS)
		and library != null)

	# A palette by Find a command's New parts palette, renamed by typing, deleted.
	var shell: Shell = _main.get("_shell")
	_check("Find a command has New parts palette, Parts palettes and Keep the selection in a palette",
		shell.command("new_palette") != null and shell.command("palettes") != null
		and shell.command("palette_keep") != null)
	shell.run("new_palette")
	await _settle()
	var field: LineEdit = _named("palette name")
	_check("New parts palette: a palette open, its name chosen to type over (\"%s\")" % field.text,
		not _dock.palette_open().is_empty() and field.has_focus() and field.get_selected_text() == field.text)
	await _type_keys("Scratch")
	await _key(KEY_ENTER)
	await _rename_by_typing("Spare bits")
	_check("renamed by typing over its name: %s" % [_names()], _names() == ["Castle", "Spare bits"])
	more = _named("palette more")
	await _press(more)
	rows = more.get_popup()
	rows.id_pressed.emit(MORE_DELETE)
	rows.hide()
	await _frames(10)
	var ok: Button = _named("ask ok")
	_check("Delete this palette… asks first (\"%s\"), the palette still there" % (ok.text if ok != null else "none"),
		ok != null and ok.is_visible_in_tree() and _names().has("Spare bits"))
	if ok != null:
		await _press(ok)
	await _frames(10)
	_check("...Delete: gone (%s), every palette listed again" % [_names()],
		_names() == ["Castle"] and _dock.palette_open().is_empty() and _has_item("palette Castle"))
	# Keep the selection in a palette: the palette open, or a new one.
	_put("3001", 4, Vector3(0, 24, 0))
	_put("3002", 1, Vector3(100, 24, 0))
	_select(_world().bricks().filter(func(b: BrickWorld.Brick) -> bool:
		return not _store().scenery.has(b.id)).map(func(b: BrickWorld.Brick) -> int: return b.id))
	shell.run("palette_keep")
	await _settle()
	var made: Dictionary = _palette_named(str(PartShelf.palette(_dock.palette_open()).get("name", "")))
	_check("Keep the selection in a palette, none open: a new one with the two parts (%s, %s)" % [
		made.get("name", "none"), _pairs_of(made)], _pairs_of(made).size() == 2
		and _pairs_of(made).has(["3002", 1]))
	_select([])
	(_named("palette name") as LineEdit).release_focus()
	PartShelf.delete_palette(str(made.get("id", "")))
	_main.clear_model()
	await _settle()


# -- two windows ---------------------------------------------------------------------


## Another window's changes and this one's, in one file, nothing lost.
func _two_windows() -> void:
	print("")
	print("  two windows changing palettes")
	# Another window keeps Harbour and a part in Castle: its own write.
	var theirs: Array = _file_palettes()
	var gone_before: PackedStringArray = _file_gone()
	for one: Dictionary in theirs:
		if str(one["name"]) == "Castle":
			(one["entries"] as Array).append({"id": "elsewhere1", "part": "3005", "colour": 4})
	theirs.append({"id": "harbour1", "name": "Harbour", "named": 1, "entries": [
		{"id": "elsewhere2", "part": "3002", "colour": 1}]})
	await _write_file(theirs, gone_before)
	# This window keeps the part in hand: chosen from All, in yellow.
	await _press(_named("parts_place_all"))
	await _search("3070b")
	var tile: Control = _dock.show_part("3070b")
	await _frames(4)
	if tile != null:
		await _press(tile)
	_dock.choose_colour(14)
	await _frames(4)
	await _open_castle()
	await _from_add(ADD_HELD)
	var names: Array = _file_names()
	var pairs: Array = _pairs_of(_file_palette("Castle"))
	_check("another window's Harbour and its part in Castle kept beside this one's 3070b: %s, Castle %d entries"
		% [names, (_file_palette("Castle").get("entries", []) as Array).size()],
		names == ["Castle", "Harbour"] and pairs.has(["3005", 4]) and pairs.has(["3070b", 14]))
	await _until(func() -> bool: return _rows().is_empty() and _part_tiles().size() == 14, 200)
	_check("...and this window shows them: Castle's %d parts" % _part_tiles().size(), _part_tiles().size() == 14)
	await _key(KEY_ESCAPE)
	_builder().empty_hand()

	# An older copy stored over this one's, as a tab's copy arrives late.
	var older: Array = _file_palettes()
	for one: Dictionary in older:
		if str(one["name"]) == "Castle":
			one["entries"] = (one["entries"] as Array).filter(func(e: Dictionary) -> bool:
				return str(e.get("part", "")) != "3070b")
	older.append({"id": "moat1", "name": "Moat", "named": 2, "entries": []})
	await _write_file(older, _file_gone())
	var restored: bool = await _until_seconds(func() -> bool:
		var file_pairs: Array = _pairs_of(_file_palette("Castle"))
		return file_pairs.has(["3070b", 14]) and _file_names().has("Moat"), 3.0)
	_check("an older copy stored over this window's: its 3070b written back, and Moat kept: %s"
		% [_file_names()], restored)

	# Another window takes 3005 out.
	var taken: Array = _file_palettes()
	for one: Dictionary in taken:
		if str(one["name"]) == "Castle":
			one["entries"] = (one["entries"] as Array).filter(func(e: Dictionary) -> bool:
				return str(e.get("id", "")) != "elsewhere1")
	var gone: PackedStringArray = _file_gone()
	gone.append("elsewhere1")
	await _write_file(taken, gone)
	await _until_seconds(func() -> bool: return not _has_item("palette part 3005/4"), 3.0)
	_dock.choose_colour(1)
	_builder().held_part = "3002"
	await _frames(4)
	await _from_add(ADD_HELD)
	_builder().empty_hand()
	_check("what another window took out stays out, here and in the file",
		not _has_item("palette part 3005/4") and not _pairs_of(_file_palette("Castle")).has(["3005", 4]))
	await _shot("two_windows")
	_check("Castle has the gatepost still", not _assembly_of(_palette_named("Castle"), "Gatepost").is_empty())
	await _later_build()


## After an update a tab left open runs the old build beside the new one, on
## the same file: what the later build wrote, this one keeps. And a file that
## cannot be read is kept beside it before a change writes over it.
func _later_build() -> void:
	print("")
	print("  a later build's palettes, and a damaged file")
	var later: Array = _file_palettes()
	for one: Dictionary in later:
		if str(one["name"]) == "Castle":
			one["shared"] = "with the club"
			(one["entries"] as Array).append({"id": "later1", "set": "10497-1", "count": 2})
			for entry: Dictionary in one["entries"]:
				if str(entry.get("part", "")) == "3001":
					entry["note"] = "for the gate"
	await _write_file(later, _file_gone())
	await create_timer(1.5).timeout
	var tiles: int = _part_tiles().size()
	_check("a later build's entry of a kind this one does not know is not shown: %d parts, \"%s\""
		% [tiles, _status()], tiles == 14 and _status().begins_with("14 parts, 1 sub-assembly"))
	await _rename_by_typing("Castle walls")
	var walls: Dictionary = _file_palette("Castle walls")
	var whole: bool = false
	var note: String = ""
	for entry: Dictionary in walls.get("entries", []):
		if str(entry.get("id", "")) == "later1":
			whole = entry == {"id": "later1", "set": "10497-1", "count": 2}
		if str(entry.get("part", "")) == "3001":
			note = str(entry.get("note", ""))
	_check("renamed here, Castle walls keeps all a later build wrote: its entry %s, its \"shared\" (%s), 3001's note (%s)"
		% ["whole" if whole else "lost", walls.get("shared", "lost"), note if not note.is_empty() else "lost"],
		whole and str(walls.get("shared", "")) == "with the club" and note == "for the gate")

	await create_timer(1.1).timeout
	var damaged: String = "[palettes]\nlist=[{\n"
	var file := FileAccess.open(PALETTES_FILE, FileAccess.WRITE)
	file.store_string(damaged)
	file.close()
	await create_timer(1.5).timeout
	await _rename_by_typing("Castle")
	var aside: String = FileAccess.get_file_as_string(PALETTES_FILE + ".unreadable")
	var castle: Dictionary = _file_palette("Castle")
	_check("a damaged file: kept beside it as it was (%d bytes), and this window's palettes written: %s, Castle %d entries"
		% [aside.length(), _file_names(), (castle.get("entries", []) as Array).size()],
		aside == damaged and _file_names() == ["Castle", "Harbour", "Moat"]
		and (castle.get("entries", []) as Array).size() == 16)


## The open palette renamed as a person does: its name in the line chosen
## and typed over, then Return.
func _rename_by_typing(name: String) -> void:
	var field: LineEdit = _named("palette name")
	await _click(field.get_global_rect().get_center())
	await _key(KEY_A, true)
	await _type_keys(name)
	await _key(KEY_ENTER)
	await _frames(4)


## Palettes, then Castle's tile: two presses.
func _open_castle() -> void:
	await _press(_named("palettes"))
	var row: Control = _named("palette Castle")
	if row != null:
		await _press(row)


# -- a phone's Parts sheet -------------------------------------------------------------

func _phone_walk() -> void:
	Phone._on = 1
	Phone._wide = false
	Input.emulate_touch_from_mouse = true
	await _open_app()
	var phone: PhoneShell = _main.get("_phone") as PhoneShell
	if not _check("a phone's layout (PhoneShell)", phone != null):
		return
	phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
		ShellPrefs.interface_size(), true)
	await _frames(30)
	_tag = "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]
	# Castle made as the desk makes it: twelve parts and the gatepost.
	var castle: String = PartShelf.make_palette("Castle")
	PartShelf.keep_parts(castle, PARTS)
	var post: Array = []
	for one: Array in POST:
		post.append(_put(str(one[0]), int(one[1]), one[2]))
	var held: Array = Carry.gather(_world(), _main.get("_library"), post, false, true)
	PartShelf.keep_assembly(castle, "Gatepost", Carry.as_ldraw(held), held.size())
	_main.clear_model()
	await _frames(10)
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(30)
		await _phone_sheet(phone, "dark" if dark else "light")
	BwTheme.set_dark(self, true)


func _phone_sheet(phone: PhoneShell, theme: String) -> void:
	print("\n  %s, a phone's Parts sheet, %s" % [theme, _tag])
	await _tap(phone.controls_by_name().get("phone_parts"))
	await _frames(20)
	var parts: Control = phone.get("_parts")
	var browser: PartsDock = phone.browser as PartsDock
	if not _check("%s: Parts opens the browser in its sheet" % theme, browser != null
			and browser.is_visible_in_tree()):
		return
	_dock = browser
	parts.call("open", "full")
	await _frames(12)
	# Palettes on the strip, or under More… where the strip has no room.
	var chip: Control = _named("palettes")
	if chip == null or not chip.is_visible_in_tree():
		await _tap(_named("parts_more_kinds"))
		await _frames(6)
		chip = (_dock.get("_place_twins") as Dictionary).get(PartsDock.PALETTES)
	_check("%s: Palettes to tap (%s)" % [theme, chip.name if chip != null else "none"],
		chip != null and chip.is_visible_in_tree())
	await _tap(chip)
	await _frames(10)
	var row: Control = _named("palette Castle")
	_check("%s: Palettes lists Castle's tile" % theme, row != null)
	await _pictures_drawn()
	await _shot("phone_%s_list" % theme)
	await _tap(row)
	await _frames(10)
	var sheet: Rect2 = browser.get_global_rect().grow(1.0)
	var line: Array = ["palette back", "palette name", "palette add", "palette more"]
	var outside: Array = line.filter(func(name: String) -> bool:
		var one: Control = _named(name)
		return one == null or not one.is_visible_in_tree() or not sheet.encloses(one.get_global_rect()))
	_check("%s: Castle open, its line whole inside the sheet (%s outside)" % [theme, outside],
		outside.is_empty() and _part_tiles().size() == 12 and _has_item("sub-assembly Gatepost"))
	# In points as a phone draws them (phoneparts' measure of its search).
	var k: float = Phone.per_point(root)
	var add: Control = _named("palette add")
	var tall: float = add.get_global_rect().size.y / k if add != null else 0.0
	_check("%s: Add a finger's target (%.0f points tall)" % [theme, tall], add != null and tall >= 43.5)
	await _pictures_drawn()
	await _shot("phone_%s_castle" % theme)
	var slope: Control = await _in_sight("palette part 3039/4")
	if slope != null:
		await _tap(slope)
	await _frames(10)
	_check("%s: a part tapped is in hand in its own colour (%s in %d)" % [theme, _builder().held_part,
		_builder().held_color], _builder().held_part == "3039" and _builder().held_color == 4)
	_builder().empty_hand()
	for one: Control in phone.get("_sheets"):
		if bool(one.call("is_open")):
			one.call("close")
	await _frames(10)


func _tap(control: Control) -> void:
	if control == null:
		_check("a control to tap", false)
		return
	var at: Vector2 = root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5))
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = at
		touch.pressed = down
		Input.parse_input_event(touch)
		await _frames(3 if down else 6)


# -- what the browser and the file hold ----------------------------------------------------


func _palette_named(name: String) -> Dictionary:
	for one: Dictionary in PartShelf.palettes():
		if str(one["name"]) == name:
			return one
	return {}


func _names() -> Array:
	return PartShelf.palettes().map(func(one: Dictionary) -> String: return str(one["name"]))


func _entries(name: String) -> int:
	return (_palette_named(name).get("entries", []) as Array).size()


func _pairs_of(one: Dictionary) -> Array:
	var out: Array = []
	for entry: Dictionary in one.get("entries", []):
		if entry.has("part"):
			out.append([str(entry["part"]), int(entry["colour"])])
	return out


func _assembly_of(one: Dictionary, name: String) -> Dictionary:
	for entry: Dictionary in one.get("entries", []):
		if entry.has("ldraw") and str(entry["name"]) == name:
			return entry
	return {}


func _same_pairs(got: Array, wanted: Array) -> bool:
	if got.size() != wanted.size():
		return false
	for pair: Array in wanted:
		if not got.has([str(pair[0]), int(pair[1])]):
			return false
	return true


func _file_palettes() -> Array:
	var file := ConfigFile.new()
	if file.load(PALETTES_FILE) != OK:
		return []
	return (file.get_value("palettes", "list", []) as Array).duplicate(true)


func _file_gone() -> PackedStringArray:
	var file := ConfigFile.new()
	if file.load(PALETTES_FILE) != OK:
		return PackedStringArray()
	return PackedStringArray(file.get_value("palettes", "gone", PackedStringArray()))


func _file_names() -> Array:
	return _file_palettes().map(func(one: Dictionary) -> String: return str(one["name"]))


func _file_palette(name: String) -> Dictionary:
	for one: Dictionary in _file_palettes():
		if str(one["name"]) == name:
			return one
	return {}


## Written as another window writes it, a second on so its time differs.
func _write_file(palettes: Array, gone: PackedStringArray) -> void:
	await create_timer(1.1).timeout
	var file := ConfigFile.new()
	file.set_value("palettes", "list", palettes)
	file.set_value("palettes", "gone", gone)
	file.save(PALETTES_FILE)


## What the browser lists: each item [PartInfo or null, ..., key, kept].
func _items() -> Array:
	return _dock.get("_items")


## The parts of the palette open, as listed: [[part, colour], ...].
func _part_tiles() -> Array:
	var out: Array = []
	for item: Array in _items():
		if item[0] != null and item.size() > 5 and (item[5] as Dictionary).has("entry"):
			var key: String = str(item[4])
			out.append([key.get_slice("/", 0), int(key.get_slice("/", 1))])
	return out


## The palettes listed (every palette shown), by name.
func _rows() -> Array:
	var out: Array = []
	for item: Array in _items():
		if item.size() > 5 and (item[5] as Dictionary).has("one"):
			out.append(str(((item[5] as Dictionary)["one"] as Dictionary)["name"]))
	return out


## Whether the browser lists what its control would be called by
## ("palette part 3001/4", "sub-assembly Gatepost", "palette Castle").
func _has_item(name: String) -> bool:
	return _index_of(name) >= 0


func _index_of(name: String) -> int:
	var items: Array = _items()
	for n: int in items.size():
		var item: Array = items[n]
		var kept: Dictionary = item[5] if item.size() > 5 else {}
		var called: String = ""
		if item[0] != null and kept.has("entry"):
			called = "palette part " + str(item[4])
		elif kept.has("assembly"):
			called = "sub-assembly " + str((kept["assembly"] as Dictionary)["name"])
		elif kept.has("one"):
			called = "palette " + str((kept["one"] as Dictionary)["name"])
		if called == name:
			return n
	return -1


## The tile [param name] names, scrolled into the browser's sight, as a
## person scrolls to it; null where it is not listed.
func _in_sight(name: String) -> Control:
	var at: int = _index_of(name)
	if at < 0:
		return null
	(_dock.grid() as Control).call("reveal", at)
	await _frames(4)
	return _named(name)


func _status() -> String:
	return (_dock.get("_status") as Label).text


func _last_said() -> String:
	return _said.back() if not _said.is_empty() else ""


func _beside_favourites(chip: Control) -> bool:
	var favourites: Control = _named("parts_place_favourites")
	return favourites != null and chip.get_parent() == favourites.get_parent() \
		and chip.get_index() == favourites.get_index() + 1


func _named(name: String) -> Control:
	return _dock.controls_by_name().get(name)


## Each tile's picture in sight drawn, a few seconds at most.
func _pictures_drawn() -> void:
	await _until(func() -> bool:
		for cell: Control in (_dock.grid() as Control).call("visible_cells"):
			var tile: ThumbTile = cell.get("tile")
			if not tile.part_id.is_empty() and (tile.state != ThumbTile.State.READY or tile.texture == null):
				return false
		return true, 600)


## Add pressed, and its row chosen, as a person chooses it.
func _from_add(row: int) -> void:
	var add: MenuButton = _named("palette add")
	await _press(add)
	var popup: PopupMenu = add.get_popup()
	var at: int = popup.get_item_index(row)
	_check("Add opens, its row \"%s\" there to choose" % popup.get_item_text(at),
		popup.visible and at >= 0 and not popup.is_item_disabled(at))
	popup.id_pressed.emit(row)
	popup.hide()
	await _frames(10)


# -- the model ---------------------------------------------------------------------


func _put(part: String, colour: int, at: Vector3) -> int:
	var where := Transform3D(Basis.IDENTITY, at)
	var brick_id: int = _world().add_brick(part, colour, where)
	_builder().register(brick_id, part, where)
	return brick_id


func _select(ids: Array) -> void:
	var builder: Builder = _builder()
	builder.selection.clear()
	for brick_id: Variant in ids:
		builder.selection[int(brick_id)] = true
	builder.selection_changed.emit(builder.selection.size())


func _count() -> int:
	return _world().brick_count() - _store().scenery.size()


## Each brick's part, colour, turn and place from the first, sorted.
func _post_shape(bricks: Array) -> Array:
	var sorted: Array = bricks.duplicate()
	sorted.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool:
		return a.transform.origin.y < b.transform.origin.y)
	var out: Array = []
	if sorted.is_empty():
		return out
	var first: Vector3 = (sorted[0] as BrickWorld.Brick).transform.origin
	for brick: BrickWorld.Brick in sorted:
		out.append([brick.part_id, brick.color_code, brick.transform.basis, brick.transform.origin - first])
	return out


func _same_shape(a: Array, b: Array) -> bool:
	if a.size() != b.size() or a.is_empty():
		return false
	for n: int in a.size():
		if a[n][0] != b[n][0] or a[n][1] != b[n][1]:
			return false
		if not (a[n][2] as Basis).is_equal_approx(b[n][2]):
			return false
		if ((a[n][3] as Vector3) - (b[n][3] as Vector3)).length() > 0.01:
			return false
	return true


## The pointer moved over the baseplate until what is held can go down.
func _somewhere_free() -> Vector2:
	var middle: Vector2 = _camera().unproject_position(Vector3(0, 0, 0))
	for dy: int in range(-60, 61, 10):
		for dx: int in range(-60, 61, 10):
			var at: Vector2 = middle + Vector2(dx, dy)
			await _move(at)
			if _builder().can_place():
				return at
	return Vector2.INF


# -- the window, as a person uses it --------------------------------------------


## Typed into the browser's search, and its answer waited for.
func _search(text: String) -> void:
	_dock.search_for(text)
	for _n: int in 300:
		await process_frame
		if not _dock.searching() and str(_dock.get("answered_for")) == text:
			break
	await _frames(8)


## Keys typed into whatever has the keys.
func _type_keys(text: String) -> void:
	for letter: String in text:
		var code: int = letter.to_upper().unicode_at(0)
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = code as Key
			event.physical_keycode = code as Key
			event.unicode = letter.unicode_at(0)
			event.shift_pressed = letter != letter.to_lower()
			event.pressed = down
			Input.parse_input_event(event)
			await process_frame
	await _frames(3)


## A press at the middle of [param control].
func _press(control: Control) -> void:
	if control == null:
		_check("a control to press", false)
		return
	await _click(control.get_global_rect().get_center())


func _click(at: Vector2) -> void:
	await _move(at)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames(2)
	await _frames(6)


func _right_click(at: Vector2) -> void:
	await _move(at)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_RIGHT if down else 0
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames(2)
	await _frames(4)


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	Input.warp_mouse(event.position)
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames(3)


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


func _as_event(at: Vector2) -> Vector2:
	return root.get_final_transform() * at


func _until(done: Callable, most: int = 600) -> bool:
	for _n: int in most:
		if done.call():
			return true
		await process_frame
	return bool(done.call())


func _until_seconds(done: Callable, seconds: float) -> bool:
	var until: int = Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if done.call():
			return true
		await process_frame
	return bool(done.call())


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _shot(name: String) -> void:
	await _frames(10)
	await RenderingServer.frame_post_draw
	var path: String = _pictures.path_join("%s_%s.png" % [name, _tag])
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
