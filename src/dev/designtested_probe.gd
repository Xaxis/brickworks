## Every part a fresh design places is a real element in a colour it was made
## in, and the Tested mark and the designer keep one rule for stickers
## (designtested, 12-07), headless:
##
##   godot --headless --path . --script src/dev/designtested_probe.gd
##
## Of roofdesign's five fresh designs (bench/results/roofdesign-2026-12-07),
## three missed Tested 4/4 on what the designer itself put in:
## - the chalet stood on Baseplate 16 x 24 and 8 x 24 in White, never made in
##   it: a design's floor is laid in the nearest colour every plate of it was
##   made in (ModelFloor.made_colour), and said;
## - its skier wore a Knit Cap in Blue, never made: add_minifig puts each part
##   and accessory in the nearest colour it was made in
##   (FigureTool.made_colours), and says it;
## - the station's name board, a sticker the designer drew, was refused as
##   "made here": a sticker drawn here is the model's own sheet, as a set's,
##   and passes; a part made here still does not.
extends SceneTree

var _failures: int = 0
var _library: PartLibrary
var _store: ModelStore


func _initialize() -> void:
	_run()


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	_store = ModelStore.new()
	_store.world = world
	_store.library = _library
	_store.builder = builder
	_store.keeps = false
	await process_frame

	print("\nthe chalet's floor: 24 x 24 studs in White")
	var white := ModelFloor.make(ModelFloor.BASEPLATE, 24, 24, 15)
	var named: String = white.plates_named(_library)
	var made: int = white.made_colour(_library)
	var every: bool = true
	for plate: Array in white.plates():
		var info: PartLibrary.PartInfo = _library.parts.get(str(plate[0]))
		every = every and info != null and not info.never_made_in(made)
	print("  plates %s; laid in %d %s" % [named, made, _library.color(made).name])
	# A part's one name says a size "16×24" since 9cead6c29 (12-08), as the
	# tile does; this read the catalogue's "16 x 24" (trainfix2).
	_ok(made != 15 and every and named.contains("16×24") and named.contains("8×24"),
		"laid in a colour each of its plates (%s) was made in, not White" % named)
	var green := ModelFloor.make(ModelFloor.BASEPLATE, 32, 32, 2)
	_ok(green.made_colour(_library) == 2, "a 32 x 32 in Green, which it was made in, stays Green")
	var box := AABB(Vector3(-150, 0, -110), Vector3(300, 200, 220))
	var fitted: ModelFloor = white.fitted_to(box)
	_ok(fitted.across == 24 and fitted.deep == 16 and fitted.colour == 15,
		"fitted to a model 15 x 11 studs: %d x %d, its colour kept for made_colour to judge"
			% [fitted.across, fitted.deep])

	print("\nthe chalet's skier: a knit cap in Blue")
	var cap: String = FigureTool.choose(_library, "headwear", "knit cap")
	var cap_info: PartLibrary.PartInfo = _library.parts.get(cap)
	var figure := Minifig.new()
	figure.colours["headwear"] = 1
	var parts: Array[Dictionary] = [{"slot": "headwear", "part": cap, "color": 1, "at": Transform3D.IDENTITY}]
	var said: PackedStringArray = FigureTool.made_colours(figure, parts, _library)
	var now: int = int(parts[0]["color"])
	print("  %s (%s): %s" % [cap, cap_info.name if cap_info != null else "?", " ".join(said)])
	_ok(cap_info != null and cap_info.never_made_in(1) and now != 1 and not cap_info.never_made_in(now)
			and int(figure.colours["headwear"]) == now and said.size() == 1 and said[0].contains("never made in 1"),
		"put in %d %s, a colour it was made in, the figure's own colour with it, and said" % [now,
			_library.color(now).name])
	var red: Array[Dictionary] = [{"slot": "torso", "part": "973", "color": 4, "at": Transform3D.IDENTITY}]
	_ok(FigureTool.made_colours(Minifig.new(), red, _library).is_empty() and int(red[0]["color"]) == 4,
		"a torso in Red, which it was made in, is left as it is and nothing said")

	print("\na name board: a sticker drawn here on a tile")
	var picture := Image.create(64, 16, false, Image.FORMAT_RGBA8)
	picture.fill(Color(0.8, 0.1, 0.1))
	var sticker: Dictionary = Stickers.make(_library, picture, Vector2(76.0, 16.0), "Probe Name Board", false)
	var sticker_id: String = str(sticker.get("id", ""))
	_ok(Stickers.is_sticker(_library, sticker_id), "the sticker %s is one of ours" % sticker_id)
	var text: String = "\n".join(PackedStringArray([
		"0 FILE model.ldr", "0 Name: model.ldr", "0 Author: probe",
		"1 72 0 0 0 1 0 0 0 1 0 0 0 1 3020.dat",
		"1 15 0 -8 -10 1 0 0 0 1 0 0 0 1 2431.dat",
		"1 15 0 -16 -10 1 0 0 0 1 0 0 0 1 %s.dat" % sticker_id, ""]))
	var tested: Dictionary = (await SharedPages.attach_tested(text, _library, _store))["tested"]
	var parts_test: Dictionary = (tested.get("tests", {}) as Dictionary).get("parts", {})
	print("  parts: %s" % str(parts_test))
	_ok(bool(parts_test.get("ok", false)) and str(parts_test.get("why", "")).contains("1 sticker drawn for its own sheet"),
		"Tested's parts test passes it, the sticker counted as its own sheet's")

	print("%d FAILED" % _failures if _failures else
		"a design's floor and figures are in colours they were made in, and its own stickers pass Tested")
	quit(1 if _failures else 0)


func _ok(passed: bool, said: String) -> void:
	print("  %s  %s" % ["ok  " if passed else "FAIL", said])
	if not passed:
		_failures += 1
