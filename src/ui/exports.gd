## What Export writes besides the LDraw file: a picture of the model, its
## parts list for BrickLink, Rebrickable or LEGO® Pick a Brick, the model as a
## BrickLink Studio file, and the model as a 3D file. See [Picture],
## [ShopLists], [StudioIo], [MeshExport].
class_name Exports
extends Node

## The size of the picture inside a Studio file, which Studio shows for
## it in its own Open dialog.
const STUDIO_THUMBNAIL := Vector2i(800, 600)

var world: BrickWorld
var library: PartLibrary
## The model's text, for the Studio file.
var store: ModelStore
var scenery: Dictionary = {}
var say: Callable = func(_line: String) -> void: pass
## The model's name, for the file's.
var named: Callable = func() -> String: return "Model"
## Where files go on the desktop; the Downloads folder when empty. A probe
## points it at a folder of its own. A person's own press asks instead
## ([param asking] on each: SaveTo).
var folder: String = ""

var picture: Picture


func _ready() -> void:
	picture = Picture.new()
	add_child(picture)


func take_picture(asking: bool = false) -> String:
	if world.brick_count() - scenery.size() <= 0:
		say.call("Nothing to take a picture of")
		return ""
	if not Picture.possible():
		say.call("No picture: a run with no window draws nothing")
		return ""
	# The model named in the file: one opened while the person chooses where,
	# or while it is drawn, is never saved under this one's name.
	var model: int = store.model_now()
	var to: String = await _where(_file("png"), asking)
	if to.is_empty():
		return ""
	if store.model_now() != model:
		return _refused(model, "")
	say.call("Taking the picture…")
	var still: Callable = store.still_as_now()
	var image: Image = await picture.take()
	if not still.call():
		return _refused(model, CHANGED)
	if image == null:
		say.call("Nothing to take a picture of")
		return ""
	var line: String = Picture.keep(image, to.get_file(), to.get_base_dir())
	say.call(line)
	return line


## A shop's list of the model's parts: [param shop] "bricklink",
## "rebrickable" or "pickabrick". [param wants]: what a BrickLink wanted list
## asks of each item; the person's last choice when null (ShopLists.Wants).
func shop_list(shop: String, skip: Dictionary = {}, asking: bool = false,
		wants: ShopLists.Wants = null) -> String:
	# [param skip]: the bricks to leave off besides the baseplate, for the
	# list of one part of what is built (a brickified model, from its panel).
	var left: Dictionary = scenery
	if not skip.is_empty():
		left = scenery.duplicate()
		left.merge(skip)
	var stock: Inventory = Inventory.of(world, library, left)
	if stock.lots.is_empty():
		say.call("Nothing to list yet")
		return ""
	return await stock_list(shop, stock, "", asking, wants)


## A shop's list of [param stock], any parts list: the model's, or what
## Compare says to buy to build one set or model from another (CompareView,
## PartsCompare). [param named_as] names its file, the model's name when empty.
func stock_list(shop: String, stock: Inventory, named_as: String = "", asking: bool = false,
		wants: ShopLists.Wants = null) -> String:
	if shop == "pickabrick":
		return await _pick_a_brick(stock, asking, named_as)
	if shop == "bricklink_add":
		return _to_bricklink(stock, wants)
	# The parts list itself (ShopMenu's "Parts list (.csv)"), as the parts
	# list's Buy or export writes it: a spreadsheet, or a shop's bulk-add box.
	if shop == "csv":
		var where: String = await _where(_file("csv", "_parts", named_as), asking)
		if where.is_empty():
			return ""
		var written: String = _give(stock.to_csv(), where.get_file(), "text/csv", where.get_base_dir())
		say.call(written)
		return written
	var made: Dictionary
	var file_name: String
	var mime: String
	if shop == "bricklink" or shop == "brickowl":
		if wants == null:
			wants = ShopLists.Wants.kept()
		# Brick Owl's wishlist import reads BrickLink's XML: one list, two
		# shops, the file named for the one it is for.
		made = ShopLists.bricklink_xml(stock, library, wants)
		file_name = _file("xml", "_" + shop, named_as)
		mime = "application/xml"
	else:
		made = ShopLists.rebrickable_csv(stock)
		file_name = _file("csv", "_rebrickable", named_as)
		mime = "text/csv"
	var to: String = await _where(file_name, asking)
	if to.is_empty():
		return ""
	var line: String = _give(str(made["text"]), to.get_file(), mime, to.get_base_dir())
	if shop == "bricklink" and not wants.words().is_empty():
		line += " — " + wants.words()
	if int(made["left_out"]) > 0:
		line += " — %d of %s left off: %s" % [int(made["left_out"]), Counted.of(stock.lots.size(), "lot"),
			ShopLists.why_left_off(made, "rebrickable" if shop == "rebrickable" else "bricklink")]
	if not ShopLists.stand_in_words(made).is_empty():
		line += " — " + ShopLists.stand_in_words(made)
	if shop == "brickowl" and Download.handed(line):
		Outside.open_link(BRICKOWL_WISHLISTS)
		line += " — Brick Owl's wishlists opened: Import, and choose this file"
	say.call(line)
	return line


## Where a builder pastes a BrickLink wanted list's XML (Wanted › Upload),
## and where Brick Owl keeps a person's wishlists, whose Import reads it.
const BRICKLINK_UPLOAD := "https://www.bricklink.com/v2/wanted/upload.page"
const BRICKOWL_WISHLISTS := "https://www.brickowl.com/wishlist"
## What the last one-press wanted list put on the clipboard, for a check: a
## window under Xvfb has no clipboard of its own to read it back from.
static var copied: String = ""


## Studio's Add to Wanted List, in one press and with no key (buyparts): the
## wanted list's XML (ShopLists.bricklink_xml, as the file is written) put
## on the clipboard and BrickLink's upload page opened, where Upload
## BrickLink XML format takes it pasted. What it says names what was left
## off, as the file's line does.
func _to_bricklink(stock: Inventory, wants: ShopLists.Wants) -> String:
	if wants == null:
		wants = ShopLists.Wants.kept()
	var made: Dictionary = ShopLists.bricklink_xml(stock, library, wants)
	if int(made["lots"]) == 0:
		var none: String = "No lot has a BrickLink number: nothing to put on a wanted list"
		say.call(none)
		return none
	DisplayServer.clipboard_set(str(made["text"]))
	copied = str(made["text"])
	Outside.open_link(BRICKLINK_UPLOAD)
	var line: String = ("Copied %s for BrickLink, and its upload page opened: choose Upload BrickLink XML format, "
		+ "paste, and Proceed") % Counted.of(int(made["lots"]), "lot")
	if not wants.words().is_empty():
		line += " — " + wants.words()
	if int(made["left_out"]) > 0:
		line += " — %d of %s left off: %s" % [int(made["left_out"]), Counted.of(stock.lots.size(), "lot"),
			ShopLists.why_left_off(made, "bricklink")]
	if not ShopLists.stand_in_words(made).is_empty():
		line += " — " + ShopLists.stand_in_words(made)
	say.call(line)
	return line


## The parts LEGO's Pick a Brick sells, as its list upload takes them
## (ShopLists.pick_a_brick): NAME_pickabrick.csv, or past 400 elements one
## file a 400, NAME_pickabrick_1.csv, _2.csv… beside the one chosen (in a
## browser, one .zip of them, as an OBJ and its colours come). What it says
## names the parts not on it, for the person to find elsewhere.
func _pick_a_brick(stock: Inventory, asking: bool, named_as: String = "") -> String:
	var made: Dictionary = ShopLists.pick_a_brick(stock)
	var files: PackedStringArray = made["files"]
	if files.is_empty():
		var none: String = "No LEGO® element number is known for any part: nothing for Pick a Brick"
		say.call(none)
		return none
	# Past 400 elements, NAME_1.csv, _2.csv… go beside it, each free too.
	var beside := PackedStringArray()
	if files.size() > 1:
		for n: int in files.size():
			beside.append("_%d.csv" % (n + 1))
	var to: String = await _where(_file("csv", "_pickabrick", named_as), asking, beside)
	if to.is_empty():
		return ""
	var line: String
	if files.size() == 1:
		line = _give(files[0], to.get_file(), "text/csv", to.get_base_dir())
	else:
		var base: String = to.get_file().get_basename()
		var members: Array = []
		for n: int in files.size():
			members.append(["%s_%d.csv" % [base, n + 1], files[n].to_utf8_buffer()])
		if OS.has_feature("web"):
			line = _give_bytes(StudioIo.zip(members), base + ".zip", "application/zip")
		else:
			var paths := PackedStringArray()
			for member: Array in members:
				var one: String = _give_bytes(member[1], member[0], "text/csv", to.get_base_dir())
				if not one.begins_with("Wrote "):
					say.call(one)
					return one
				paths.append(one)
			# Show in folder shows the first.
			SaveTo.wrote(Download.path_of(paths[0]))
			line = Download.joined(paths)
	if not Download.handed(line):
		say.call(line)
		return line
	line += " — %s, %s, to upload at LEGO® Pick a Brick" % [
		Counted.of(int(made["lines"]), "element"), Counted.of(int(made["pieces"]), "piece")]
	if files.size() > 1:
		line += " — in %d files of %d lines at most, as Pick a Brick takes them" % [
			files.size(), ShopLists.PICK_A_BRICK_LINES]
	var over: Dictionary = made["over"]
	if not over.is_empty():
		var asked := PackedStringArray()
		for element: String in over:
			asked.append("%d more of %s" % [int(over[element]), element])
		line += " — Pick a Brick takes %d of an element: add by hand %s" % [
			ShopLists.PICK_A_BRICK_MOST, ", ".join(asked)]
	if not ShopLists.stand_in_words(made).is_empty():
		line += " — " + ShopLists.stand_in_words(made)
	var missing: Array[Inventory.Lot] = made["missing"]
	if not missing.is_empty():
		var named: PackedStringArray = ShopLists.named_lots(missing)
		var shown: PackedStringArray = named.slice(0, MOST_NAMED)
		line += " — not on it, with no LEGO® element number known: %s" % "; ".join(shown)
		if named.size() > shown.size():
			line += "; and %s more" % Counted.of(named.size() - shown.size(), "lot")
	say.call(line)
	return line


## The most lots a Pick a Brick list's line names as not on it.
const MOST_NAMED := 24


## The model as a BrickLink Studio file (.io): its LDraw, with the build
## order, and a picture of it, in a zip. See [StudioIo].
func studio_io(asking: bool = false) -> String:
	if store == null or world.brick_count() - scenery.size() <= 0:
		say.call("Nothing to export")
		return ""
	# The model asked for: one opened while the person chooses where, or while
	# it is written, is not written as this one (ModelStore.model_now).
	var model: int = store.model_now()
	var to: String = await _where(SubmodelFile.named(str(named.call()), ".io"), asking)
	if to.is_empty():
		return ""
	say.call("Writing the Studio file…")
	var text: String = await store.text_for_file(store.title_given(str(named.call())),
		"Writing the Studio file…", model)
	if text.is_empty():
		say.call(_stopped(model, "Stopped writing the Studio file"))
		return ""
	# A headless run draws nothing (Picture.possible), and a Studio file
	# without its picture is still the model.
	var thumbnail := PackedByteArray()
	var image: Image = await picture.take(STUDIO_THUMBNAIL)
	if store.model_now() != model:
		say.call(_stopped(model, ""))
		return ""
	if image != null and not image.is_empty():
		thumbnail = image.save_png_to_buffer()
	var bytes: PackedByteArray = StudioIo.pack(text, thumbnail, ModelStore.count_in(text),
		studio_parts(world, library))
	var line: String = _give_bytes(bytes, to.get_file(), "application/octet-stream",
		to.get_base_dir())
	say.call(line)
	return line


## The model's prints and stickers as Studio carries a decorated part, for
## an .io's CustomParts/: file name -> text (StudioDecor.studio_text). The
## model.ldr beside them carries them as LDraw has them, TEXMAP and !DATA,
## for every other program and for opening here again.
static func studio_parts(model: BrickWorld, parts: PartLibrary) -> Dictionary:
	var out: Dictionary = {}
	for item: Variant in model.bricks():
		var id: String = (item as BrickWorld.Brick).part_id
		if out.has(id + ".dat"):
			continue
		var text: String = parts.custom_source(id)
		var mesh: Lbm.PartMesh = parts.mesh_for(id)
		if text.is_empty() or mesh == null or not PartPrints.has_pictures(text):
			continue
		# The part maker that writes it is compiled only for a model with a
		# print: named here, it was 250 KB of Export's first use, 171-394 ms
		# in a browser (leaves2, 2026-11-05).
		out[id + ".dat"] = Later.script(&"StudioDecor").studio_text(id, text, mesh.print_files)
	return out


## Every saved model in one .zip, each the .ldr it is kept as: File, Export,
## All my models, and the warning shown where a browser may clear them
## (StorageOffer). On the web a person's models are in the browser and
## nowhere else, and this is a copy of their own that outlives it.
func all_models(asking: bool = false) -> String:
	var members: Array = []
	for entry: ModelStore.Entry in store.list_saved():
		members.append([entry.path.get_file(), FileAccess.get_file_as_bytes(entry.path)])
	if members.is_empty():
		say.call("No saved models to download yet")
		return ""
	var to: String = await _where("brickworks_models_%s.zip" % Time.get_date_string_from_system(),
		asking)
	if to.is_empty():
		return ""
	var line: String = _give_bytes(StudioIo.zip(members), to.get_file(), "application/zip",
		to.get_base_dir())
	line += " — " + Counted.of(members.size(), "model", "models")
	say.call(line)
	return line


# -- subexport (APP_UX7 #19): a sub-model as a file of its own -----------------


## The sub-model at [param path] in the model tree as a file of its own, with
## its own sub-models and steps (SubmodelFile): the tree's menu, and
## export_model's submodel over MCP. Its lines are the ones File › Export
## writes for it in the whole model's file. Named as that file names it: a
## plain .ldr, or an .mpd when it has sub-models of its own.
func submodel(path: String, asking: bool = false) -> String:
	var whole: SubmodelFile.Whole = await _whole_model("Exporting %s…" % Assemblies.label(path))
	if whole == null:
		return ""
	var made: SubmodelFile.Made = SubmodelFile.cut(whole, path)
	if made == null:
		var none: String = "%s is not a sub-model of this model" % Assemblies.label(path)
		say.call(none)
		return none
	var to: String = await _where(made.name, asking)
	if to.is_empty():
		return ""
	var line: String = _give(made.text, to.get_file(), "text/plain", to.get_base_dir())
	if Download.handed(line):
		line += " — %s: %s" % [made.title, _made_words(made)]
	say.call(line)
	return line


## Each sub-model of the model as a file of its own, each definition once, in
## one .zip (NAME_submodels.zip): File › Export › Each sub-model, the tree's
## menu, and export_model's submodels over MCP. One file, asked where on the
## desktop, so nothing beside it is written over unasked; a browser downloads
## one file where it would block many.
func each_submodel(asking: bool = false) -> String:
	if store == null or world.brick_count() - scenery.size() <= 0:
		say.call("Nothing to export")
		return ""
	# Named for the model asked for, before the dialog: one opened while the
	# person chooses where is not zipped under this one's name.
	var model: int = store.model_now()
	var to: String = await _where(_file("zip", "_submodels"), asking)
	if to.is_empty():
		return ""
	var whole: SubmodelFile.Whole = await _whole_model("Exporting each sub-model…", model)
	if whole == null:
		return ""
	var made: Array[SubmodelFile.Made] = SubmodelFile.each(whole)
	if made.is_empty():
		var none: String = "This model has no sub-models: LDraw model writes it whole"
		say.call(none)
		return none
	var members: Array = []
	var names := PackedStringArray()
	for one: SubmodelFile.Made in made:
		members.append([one.name, one.text.to_utf8_buffer()])
		names.append(one.name)
	var line: String = _give_bytes(StudioIo.zip(members), to.get_file(), "application/zip",
		to.get_base_dir())
	if Download.handed(line):
		line += " — %s, each with its own sub-models and steps: %s" % [
			Counted.of(made.size(), "sub-model"), ", ".join(names)]
	say.call(line)
	return line


## The model's file as File › Export writes it (ModelStore.text_for_file: a
## big model's order worked out a slice at a time, [param doing] said), read
## for cutting; null when there is nothing to export or it was cancelled.
func _whole_model(doing: String, asked: int = -1) -> SubmodelFile.Whole:
	if store == null or world.brick_count() - scenery.size() <= 0:
		say.call("Nothing to export")
		return null
	var model: int = store.model_now() if asked < 0 else asked
	var text: String = await store.text_for_file(store.title_given(str(named.call())), doing, model)
	if text.is_empty():
		say.call(_stopped(model, "Stopped exporting"))
		return null
	return SubmodelFile.read(text, library.parts if library != null else {})


## What an export that wrote nothing says: that another model than
## [param model] (the one asked for, ModelStore.model_now) was opened, when
## one was, else [param words].
func _stopped(model: int, words: String) -> String:
	return "Not exported: another model was opened" if store.model_now() != model else words


## [method _stopped]'s words, said, for an export that wrote nothing.
func _refused(model: int, words: String) -> String:
	var said: String = _stopped(model, words)
	say.call(said)
	return said


## What an export says when the model was edited while it was drawn or
## written (ModelStore.still_as_now): nothing was written, as a booklet stops.
const CHANGED := "Not exported: the model changed while it was written"


## What a sub-model's file holds, in words: "24 parts, 6 steps, 2 sub-models".
static func _made_words(made: SubmodelFile.Made) -> String:
	var words: String = "%s, %s" % [Counted.of(made.parts, "part"), Counted.of(made.steps, "step")]
	if made.inside > 0:
		words += ", " + Counted.of(made.inside, "sub-model")
	return words


## File, Export, 3D model…: which format, GLB unless another was chosen
## last, and what each is for and holds.
func ask_model_3d() -> void:
	if world.brick_count() - scenery.size() <= 0:
		say.call("Nothing to export")
		return
	if _model_3d != null:
		return
	_model_3d = BwDialog.create(self, "Export a 3D model",
		"The model as a 3D file, at its real size, for Blender or another 3D program, AR, or a 3D printer.",
		"Export", "Cancel")
	_model_3d.width = 480.0
	var names := PackedStringArray()
	for format: String in MeshExport.FORMATS:
		names.append(MeshExport.NAMES[format])
	# What the chosen format is for is the field's help; why this model will
	# not go in it, its error.
	_format_field = BwField.choice("3D file format", names)
	_format_choice = _format_field.control as OptionButton
	_format_choice.item_selected.connect(func(_index: int) -> void: _describe_format())
	_model_3d.body().add_child(_format_field)
	_format_choice.select(maxi(MeshExport.FORMATS.find(_format), 0))
	_describe_format()
	var said: BwDialog.Result = await _model_3d.ask()
	_model_3d = null
	if said == BwDialog.Result.PRIMARY:
		_format = MeshExport.FORMATS[_format_choice.selected]
		model_3d(_format, true)


## The 3D export's question while it is up ([method ask_model_3d]); null otherwise.
var _model_3d: BwDialog
var _format_choice: OptionButton
var _format_field: BwField
var _format: String = "glb"
## A 3D model is being written; one at a time.
static var _writing: bool = false


## What the chosen format is for, and whether this model fits in it: OBJ,
## STL and 3MF write every triangle and are capped (MeshExport.most_triangles).
func _describe_format() -> void:
	var format: String = MeshExport.FORMATS[_format_choice.selected]
	var maker: MeshExport = _mesh_export()
	var refused: String = maker.refusal(format)
	var cap: String = ""
	if MeshExport.most_triangles.has(format):
		cap = " Up to %s triangles; this model is %s." % [
			Working.comma(int(MeshExport.most_triangles[format])),
			Working.comma(maker.triangles_in(maker.bricks()))]
	var note: String = {
		"glb": "Every part a node, in its sub-model, and each shape kept once, so any model fits. In metres. Opens in Blender, three.js and AR viewers.",
		"gltf": "The same as GLB, written as text with its data inside.",
		"obj": "Every part with its own triangles, and an .mtl of its colours. In metres." + cap,
		"stl": "One mesh of every part, in millimetres, standing on Z, for a slicer." + cap,
		"3mf": "An object for each colour, in its colour, for a slicer to give each its own filament, in millimetres on the bed." + cap,
	}[format]
	if not refused.is_empty():
		_format_field.error = refused.left(1).to_upper() + refused.substr(1) + "."
	else:
		_format_field.error = ""
		_format_field.help = note
	if _model_3d != null:
		_model_3d.primary_button().disabled = not refused.is_empty()


## What the 3D export's question says of the format chosen: its error when
## this model will not go in it, else what it is for; "" with none up.
func format_note() -> String:
	if _model_3d == null or _format_field == null:
		return ""
	return _format_field.error if not _format_field.error.is_empty() else _format_field.help


func _mesh_export() -> MeshExport:
	var maker := MeshExport.new()
	maker.world = world
	maker.library = library
	maker.scenery = scenery
	return maker


## The model as a 3D file (MeshExport): glb, gltf, obj, stl or 3mf. Downloaded in a
## browser, where an OBJ and its MTL come as one zip; on the desktop written
## where the person chose, an OBJ's MTL beside it, or to Downloads. What was
## written, or why not: the dialog, and a session over MCP (AppTools).
func model_3d(format: String, asking: bool = false) -> String:
	if _writing:
		say.call("Already writing a 3D model")
		return "Already writing a 3D model"
	var maker: MeshExport = _mesh_export()
	var refused: String = maker.refusal(format)
	if not refused.is_empty():
		say.call(refused)
		return refused
	var title: String = str(named.call())
	# The model named: one opened while the person chooses where is not
	# written under this one's name, nor one edited while it is written.
	var model: int = store.model_now()
	var to: String = await _where(MeshExport._file_base(title) + "." + format, asking,
		PackedStringArray([".mtl"]) if format == "obj" else PackedStringArray())
	if to.is_empty():
		return ""
	if store.model_now() != model:
		return _refused(model, "")
	_writing = true
	var job: Working.Job = Working.begin("Writing the model as %s…" % format.to_upper(), 0, true)
	maker.job = job
	await job.shown()
	maker.bound = store.still_as_now()
	var made: MeshExport.Made = await maker.write(format, title, to.get_file().get_basename())
	var line: String
	if maker.changed or not maker.bound.call():
		line = _stopped(model, CHANGED)
	elif made.cancelled:
		line = "Stopped writing the 3D model"
	elif not made.refused.is_empty():
		line = made.refused
	else:
		job.can_cancel = false
		job.count(0, 0)
		var files: Array = made.files
		if OS.has_feature("web") and files.size() > 1:
			job.say("Packing the OBJ and its colours…")
			files = [[str(files[0][0]).get_basename() + "_obj.zip",
				await maker.zip(files), MeshExport.MIME["zip"]]]
		job.say("Saving %s…" % str(files[0][0]))
		await job.shown()
		var said: PackedStringArray = []
		for file: Array in files:
			said.append(_give_bytes(file[1], file[0], file[2], to.get_base_dir()))
		line = Download.joined(said)
		line += " — %s parts" % Working.comma(made.parts)
		if made.shapes > 0:
			line += ", %d shapes kept once (%s triangles)" % [made.shapes,
				Working.comma(made.triangles)]
		else:
			line += ", %s triangles" % Working.comma(made.triangles)
		if made.colours == 1:
			line += " — one colour, one object"
		elif made.colours > 1:
			line += " — %d colours, an object each" % made.colours
		line += closed_words(made)
		if not made.left_out.is_empty():
			var count: int = 0
			for id: String in made.left_out:
				count += int(made.left_out[id])
			line += " — %d left out, with no shape here yet (%s)" % [count,
				ModelStore.named_counts(made.left_out)]
	job.end()
	_writing = false
	say.call(line)
	return line


## What an STL or a 3MF is to a slicer, from the check each object's mesh was
## given (ClosedMesh.open_edges): whether each object is a closed solid, and
## any that is not, named with its parts. A session told the person their
## 3MF, every object of it closed, would need repair, for want of these
## words (APP_UX8's MCP walk, x5; mcpreach). "" for a format with no check.
static func closed_words(made: MeshExport.Made) -> String:
	if not made.checked or made.parts == 0:
		return ""
	var open: int = 0
	for id: String in made.open_parts:
		open += int(made.open_parts[id])
	if made.colours > 0:
		# A 3MF: an object a colour, each of its parts closed.
		if made.open_objects.is_empty():
			return " — every object a closed solid, with nothing for a slicer to repair"
		return (" — %d of %d objects closed solids; not closed: %s, from %s, which a slicer repairs"
			% [made.objects - made.open_objects.size(), made.objects,
				", ".join(made.open_objects), ModelStore.named_counts(made.open_parts)])
	# An STL: one mesh of every part as LDraw draws it.
	if open == 0:
		return " — every part a closed solid, with nothing for a slicer to repair"
	return (" — not a closed solid: %d of %d parts are open as LDraw draws them (%s), which a "
		% [open, made.parts, ModelStore.named_counts(made.open_parts)]
		+ "slicer repairs as it loads them; a 3MF closes every part")


## The file named after the model, or [param named_as], by the rule for a
## file made from the model (SubmodelFile.titled): its pictures and lists. The
## model itself, its .io and LDraw, is named as Save as names it
## (SubmodelFile.named): Studio's Open read "kingfisher_lock,_my_version.io"
## for a model saved as "Kingfisher Lock, my version" (uxaudit14 #10).
func _file(extension: String, suffix: String = "", named_as: String = "") -> String:
	return SubmodelFile.titled(named_as if not named_as.is_empty() else str(named.call()),
		"%s.%s" % [suffix, extension])


## Where [param file_name] goes: on the desktop the path the person chose
## when [param asking] ("" when they cancelled), else [member folder] or
## Downloads, under the next name nothing has there (Download.unused: a
## session's export, with nobody to ask, replaced the last of its name);
## in a browser, its name alone. [param beside]: the endings written beside
## it under the same name (an OBJ's ".mtl").
func _where(file_name: String, asking: bool,
		beside: PackedStringArray = PackedStringArray()) -> String:
	if OS.has_feature("web"):
		return file_name
	if asking:
		return await SaveTo.ask(file_name, folder)
	return Download.unused((folder if not folder.is_empty() else Download.downloads()).path_join(
		file_name.replace("\\", "/").get_file()), beside)


## Downloaded in a browser, written into [param into] (or Downloads) on the
## desktop.
static func _give(text: String, file_name: String, mime: String,
		into: String = "") -> String:
	return _give_bytes(text.to_utf8_buffer(), file_name, mime, into)


static func _give_bytes(bytes: PackedByteArray, file_name: String, mime: String,
		into: String = "") -> String:
	return Download.give_bytes(bytes, file_name, mime, into)
