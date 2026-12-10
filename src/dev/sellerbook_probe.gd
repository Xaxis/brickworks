## A booklet a MOC seller would sell (sellerbook, 12-10; beatall's AHEAD #5),
## in the app as a person has it:
##
##   godot --path . --resolution 1280x800 --script src/dev/sellerbook_probe.gd -- --pictures=DIR
##   tools/probe.sh sellerbook_probe --pictures=DIR
##
## Needs a window: every step's picture is drawn. In the app (main.tscn),
## signed out, the 797-part corner shop open:
##   turn marks: its booklet drawn (BookletMaker, as Instructions draws it);
##     every step whose view turns 60° or more round, more than 45° up or
##     down, or whose picture's up turns 60° or more from the step before's
##     (in the model's run, and in each callout's) has the sign, or its
##     designer took it off; a step turned upside down has the flip sign,
##     the rest the turn sign, as many of each in the page as the steps say.
##     The sports car, whose step 6 is turned over, the same, with one flip
##     sign at least;
##   the parts list at the back: every one of the model's lots and pieces
##     (Inventory.of), each lot under a number to order it by: its LEGO®
##     element number, or BrickLink's for a print with none known; the first
##     page saying the lots and pieces;
##   the seller's pack: the Booklet's More, Seller's pack for Rebrickable…,
##     one press, and one zip comes out: the PDF (every page of the booklet),
##     the cover (a PNG at 150 dots an inch), the Rebrickable parts list
##     (every lot it can list, each part number checked against
##     Rebrickable's own parts table, vendor/rebrickable/parts.csv.gz) and,
##     when there is anything to look at, the check file naming it;
##   a style kept for every booklet: the house's page set up on A5 upright,
##     kept as a style; Page setup's New booklets set to it; another model
##     never set up is laid out on A5 upright and its booklet's pages are A5;
##     its margin changed gives it the style and the margin, one undo; New
##     booklets back to the booklet's own, a model never set up is on the
##     booklet's own page again.
## Pictures at 1280 x 800 (--pictures=DIR): a page with the turn sign, one
## with the flip sign, the first parts page, the zip's contents, the More
## menu and Page setup's New booklets, dark and light.
extends SceneTree

var _failures: int = 0
var _checks: int = 0
var _main: Node = null
var _shell: Shell = null
var _out: String = ""
var _theme: String = "dark"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device: this probe needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if _out.is_empty():
		_out = OS.get_user_data_dir().path_join("sellerbook_probe")
	DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	(_main.get("_store") as ModelStore).keeps = false
	_shell = _main.get("_shell") as Shell
	ThemeChoice.choose("dark")
	await _frames(10)

	print("\nthe corner shop's booklet")
	await _open("res://models/corner_shop.ldr", 700)
	var shop: Array = await _booklet("corner_shop")
	if not shop.is_empty():
		_turns(shop[0], shop[1], "corner_shop", false)
		_parts_list(shop[0], shop[1])
		(shop[0] as Node).queue_free()

	print("\nthe sports car's booklet")
	await _open("res://models/sports_car.ldr", 20)
	var car: Array = await _booklet("sports_car")
	if not car.is_empty():
		_turns(car[0], car[1], "sports_car", true)
		(car[0] as Node).queue_free()

	print("\nthe seller's pack")
	await _open("res://models/corner_shop.ldr", 700)
	await _seller_pack()

	print("\na style for every booklet")
	await _style_for_new()

	print("\nsellerbook: %d checks, %d failures" % [_checks, _failures])
	print("sellerbook: %s" % ("passed" if _failures == 0 else "FAILED"))
	ShellPrefs.put("booklet_style", "")
	_main.queue_free()
	await _frames(4)
	quit(0 if _failures == 0 else 1)


func _open(path: String, least: int) -> void:
	_main.call("_open", path)
	for _n: int in 1800:
		await process_frame
		if (_main.get("_world") as BrickWorld).brick_count() > least:
			break
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await create_timer(1.0).timeout


## The open model's booklet drawn as Instructions draws it: [maker, html].
func _booklet(name: String) -> Array:
	var world: BrickWorld = _main.get("_world") as BrickWorld
	var maker := BookletMaker.new()
	maker.library = _main.get("_library") as PartLibrary
	_main.add_child(maker)
	var started: int = Time.get_ticks_msec()
	var html: String = await maker.make(world, (_main.get("_store") as ModelStore).scenery, name)
	print("  %s: %d pages, %d steps, drawn in %.1f s" % [name, maker.document.pages.size(),
		maker.document.steps, (Time.get_ticks_msec() - started) / 1000.0])
	if not _check("its booklet is drawn", not html.is_empty() and maker.document != null):
		return []
	var file := FileAccess.open(_out.path_join(name + "_instructions.html"), FileAccess.WRITE)
	file.store_string(html)
	file.close()
	return [maker, html]


# -- turn and flip marks -------------------------------------------------------------


## How [param now]'s view moved from [param was]'s: degrees round, up or
## down, and of the picture's up, on the model as it stands.
static func _moved(was: Booklet.Entry, now: Booklet.Entry) -> Dictionary:
	var a: Basis = BookletStudio.basis_for(was.from, was.turn)
	var b: Basis = BookletStudio.basis_for(now.from, now.turn)
	var flat_a := Vector2(a.z.x, a.z.z)
	var flat_b := Vector2(b.z.x, b.z.z)
	var round_by: float = rad_to_deg(absf(flat_a.angle_to(flat_b))) \
		if flat_a.length() > 0.01 and flat_b.length() > 0.01 else 0.0
	var pitch: float = rad_to_deg(absf(asin(clampf(b.z.normalized().y, -1.0, 1.0))
		- asin(clampf(a.z.normalized().y, -1.0, 1.0))))
	var up: float = rad_to_deg(a.y.angle_to(b.y))
	return {"round": round_by, "pitch": pitch, "up": up,
		"due": round_by >= 59.99 or pitch > 45.0 or up >= 59.99, "over": up > 90.0}


func _turns(maker: BookletMaker, html: String, name: String, want_flip: bool) -> void:
	# The model's own run of steps, in page order, and each callout's.
	var runs: Array = [[]]
	for page: Booklet.Page in maker.document.pages:
		for entry: Booklet.Entry in page.entries:
			if not entry.in_callout:
				(runs[0] as Array).append(entry)
			if entry.callout != null and entry.callout.steps.size() > 1:
				runs.append(entry.callout.steps)
	var due: int = 0
	var marked: int = 0
	var missed := PackedStringArray()
	var flips: int = 0
	var flips_right: int = 0
	var wrong := PackedStringArray()
	var turned: int = 0
	var flipped: int = 0
	var turn_page: int = -1
	var flip_page: int = -1
	for run: Array in runs:
		for index: int in range(1, run.size()):
			var now: Booklet.Entry = run[index]
			var moved: Dictionary = _moved(run[index - 1], now)
			var signed: bool = now.turned or now.sign_off
			if bool(moved["due"]):
				due += 1
				if signed:
					marked += 1
				else:
					missed.append("step %d (%d° round, %d° up or down, up %d°)" % [now.number,
						roundi(moved["round"]), roundi(moved["pitch"]), roundi(moved["up"])])
				if bool(moved["over"]) and now.turned:
					flips += 1
					if now.flipped:
						flips_right += 1
					else:
						wrong.append("step %d turned over with the turn sign" % now.number)
			elif now.turned:
				wrong.append("step %d signed with no turn (%d° round)" % [now.number, roundi(moved["round"])])
			if now.turned and not bool(moved["over"]) and now.flipped:
				wrong.append("step %d turned round with the flip sign" % now.number)
	for page: Booklet.Page in maker.document.pages:
		for entry: Booklet.Entry in page.entries + _callout_steps(page):
			if entry.turned and entry.flipped:
				flipped += 1
				if flip_page < 0:
					flip_page = page.number
			elif entry.turned:
				turned += 1
				if turn_page < 0:
					turn_page = page.number
	print("  %d view turns of 60° or more (or over 45° up or down) in %d runs: %d marked; %d turned over, %d with the flip sign"
		% [due, runs.size(), marked, flips, flips_right])
	_check("every view turn has its mark: %d of %d%s" % [marked, due,
		(", missing " + ", ".join(missed.slice(0, 4))) if not missed.is_empty() else ""], marked == due)
	_check("no mark where the view did not turn, the flip sign only where it turned over%s"
		% ((": " + "; ".join(wrong.slice(0, 4))) if not wrong.is_empty() else ""), wrong.is_empty())
	_check("every step turned over has the flip sign: %d of %d" % [flips_right, flips], flips_right == flips)
	if want_flip:
		_check("the %s has a step turned over, with the flip sign (%d)" % [name, flips_right], flips_right > 0)
	var turn_signs: int = html.count("<g class=\"turn-sign\">")
	var flip_signs: int = html.count("<g class=\"flip-sign\">")
	_check("the page draws %d turn signs and %d flip signs, as many as the steps say (%d, %d)"
		% [turn_signs, flip_signs, turned, flipped], turn_signs == turned and flip_signs == flipped)
	if turn_page > 0:
		_page_picture(html, turn_page, "%s_turn_sign_page%d" % [name, turn_page])
	if flip_page > 0:
		_page_picture(html, flip_page, "%s_flip_sign_page%d" % [name, flip_page])


static func _callout_steps(page: Booklet.Page) -> Array:
	var out: Array = []
	for entry: Booklet.Entry in page.entries:
		if entry.callout != null and entry.callout.inline:
			out.append_array(entry.callout.steps)
	return out


# -- the parts list --------------------------------------------------------------


func _parts_list(maker: BookletMaker, html: String) -> void:
	var world: BrickWorld = _main.get("_world") as BrickWorld
	var stock: Inventory = Inventory.of(world, _main.get("_library") as PartLibrary,
		(_main.get("_store") as ModelStore).scenery)
	var pieces: int = 0
	var lots: int = 0
	var by_element: int = 0
	var by_bricklink: int = 0
	var unnamed := PackedStringArray()
	var first: Booklet.Page = null
	for page: Booklet.Page in maker.document.pages:
		if page.kind != "parts":
			continue
		if first == null:
			first = page
		for cell: Array in page.cells:
			var lot: Booklet.Lot = cell[0]
			lots += 1
			pieces += lot.count
			if not lot.element.is_empty():
				by_element += 1
			elif not lot.bricklink.is_empty():
				by_bricklink += 1
			else:
				unnamed.append("%s %s" % [lot.part_id, lot.colour])
	print("  the parts list: %d lots, %d pieces; %d by LEGO element number, %d by BrickLink's, %d by neither"
		% [lots, pieces, by_element, by_bricklink, unnamed.size()])
	_check("it lists every lot and piece of the model (%d of %d lots, %d of %d pieces)"
		% [lots, stock.lots.size(), pieces, stock.pieces], lots == stock.lots.size() and pieces == stock.pieces)
	# Each lot printed under the number its kind says: the element where one
	# is known, BrickLink's where LDraw records it, the part's own only where
	# neither is (no number of a shop is ever guessed).
	var printed_right: bool = true
	for page: Booklet.Page in maker.document.pages:
		for cell: Array in page.cells if page.kind == "parts" else []:
			var lot: Booklet.Lot = cell[0]
			var want: String = lot.element if not lot.element.is_empty() \
				else ("BL " + lot.bricklink) if not lot.bricklink.is_empty() else lot.part_id
			printed_right = printed_right and Booklet.lot_label(lot) == want \
				and html.contains(">%s</div>" % want.xml_escape())
	_check("each lot is printed under its element number, else BrickLink's, else its own", printed_right)
	print("  lots with no element number and no BrickLink number LDraw records: %d%s" % [unnamed.size(),
		(" (" + ", ".join(unnamed) + ")") if not unnamed.is_empty() else ""])
	_check("each lot's number is printed under it",
		first != null and html.count("class=\"pt ") >= lots)
	_check("the first parts page says its lots and pieces (%s)" % (first.name if first != null else ""),
		first != null and first.name == "%d lots, %d pieces" % [stock.lots.size(), stock.pieces]
		and html.contains(first.name))
	if first != null:
		_page_picture(html, first.number, "corner_shop_parts_page%d" % first.number)


func _page_picture(html: String, number: int, name: String) -> void:
	var drawer := BookletPng.new()
	root.add_child(drawer)
	var image: Image = drawer.page_image(html, number, 1280.0 / Booklet.PAGE.x)
	drawer.queue_free()
	if image != null:
		var path: String = _out.path_join(name + ".png")
		image.save_png(path)
		print("    picture: %s (%d x %d)" % [path, image.get_width(), image.get_height()])


# -- the seller's pack -------------------------------------------------------------


func _seller_pack() -> void:
	var steps: StepsBar = _main.get("_steps") as StepsBar
	if not steps.booklet_open():
		await _main.call("toggle_booklet")
	await _frames(20)
	var more: MenuButton = steps.controls_by_name().get("booklet_more") as MenuButton
	if not _check("the Booklet's More is there", more != null and more.is_visible_in_tree()):
		return
	var menu: PopupMenu = more.get_popup()
	var at: int = -1
	for index: int in menu.item_count:
		if str(menu.get_item_metadata(index)) == "seller":
			at = index
	_check("More offers Seller's pack for Rebrickable… (%s)" % (menu.get_item_text(at) if at >= 0 else "none"),
		at >= 0 and menu.get_item_text(at) == "Seller's pack for Rebrickable…")
	if at < 0:
		return
	for theme: String in ["dark", "light"]:
		ThemeChoice.choose(theme)
		_theme = theme
		await _frames(10)
		more.show_popup()
		menu.set_focused_item(at)
		await _shot("booklet_more_menu")
		menu.hide()
		await _frames(4)
	ThemeChoice.choose("dark")
	_theme = "dark"
	Download.folder = _out
	# Named after the model, as Save names it ("A small modular corner shop").
	var zip_name: String = SubmodelFile.titled((_main.get("_bar") as ModelBar).model_name(), "_rebrickable.zip")
	var stem: String = zip_name.trim_suffix("_rebrickable.zip")
	var zip_path: String = _out.path_join(zip_name)
	DirAccess.remove_absolute(zip_path)
	var started: int = Time.get_ticks_msec()
	# One press: the item, as a click on it emits it.
	menu.index_pressed.emit(at)
	var bar: ModelBar = _main.get("_bar") as ModelBar
	var said: String = ""
	var until: int = Time.get_ticks_msec() + 1800000
	while Time.get_ticks_msec() < until:
		await process_frame
		said = bar.status_text()
		if said.contains("_rebrickable.zip") or said.begins_with("Could not") or said.begins_with("Nothing") \
				or said == "Instructions stopped: the model changed":
			break
	Download.folder = ""
	var seconds: float = (Time.get_ticks_msec() - started) / 1000.0
	print("  pressed, %.1f s: %s" % [seconds, said])
	_check("one press writes the zip and says so (%s)" % said.left(200),
		said.begins_with("Wrote " + zip_name) and FileAccess.file_exists(zip_path)
		and not FileAccess.file_exists(zip_path + ".part"))
	var reader := ZIPReader.new()
	if not _check("the zip opens", reader.open(zip_path) == OK):
		return
	var files: PackedStringArray = reader.get_files()
	var sizes: Dictionary = {}
	for file: String in files:
		sizes[file] = reader.read_file(file).size()
	print("  in it: %s" % ", ".join(Array(files).map(func(f: String) -> String:
		return "%s (%d KB)" % [f, int(sizes[f]) / 1024])))
	_check("it holds the PDF, the cover and the Rebrickable parts list",
		files.has(stem + ".pdf") and files.has(stem + "_cover.png")
		and files.has(stem + "_rebrickable.csv"))
	var pdf: PackedByteArray = reader.read_file(stem + ".pdf")
	var pdf_text: String = pdf.slice(0, mini(pdf.size(), 64)).get_string_from_ascii()
	var pdf_pages: int = _pdf_pages(pdf)
	var said_pages: RegExMatch = RegEx.create_from_string("as a PDF, (\\d+) pages").search(said)
	_check("the PDF is a PDF with every page of the booklet, as poppler reads it (%d, said %s)"
		% [pdf_pages, said_pages.get_string(1) if said_pages != null else "none"],
		pdf_text.begins_with("%PDF-") and pdf_pages >= 20 and said_pages != null
		and pdf_pages == int(said_pages.get_string(1)))
	var cover := Image.new()
	var cover_ok: bool = cover.load_png_from_buffer(reader.read_file(stem + "_cover.png")) == OK
	_check("the cover is a picture of the booklet's first page at 150 dots an inch (%d x %d)"
		% [cover.get_width(), cover.get_height()], cover_ok
		and absi(cover.get_width() - roundi(Booklet.PAGE.x / 25.4 * 150.0)) <= 2)
	var csv: String = reader.read_file(stem + "_rebrickable.csv").get_string_from_utf8()
	var check: String = reader.read_file(stem + "_check.txt").get_string_from_utf8() \
		if files.has(stem + "_check.txt") else ""
	reader.close()
	if not check.is_empty():
		print("  %s_check.txt:\n    %s" % [stem, check.strip_edges().replace("\n", "\n    ")])
	_rebrickable_list(csv, check)
	await _zip_picture(zip_name, files, sizes, cover, said)


## Pages in [param pdf] as poppler reads them (pdfinfo), -1 when it cannot.
func _pdf_pages(pdf: PackedByteArray) -> int:
	var path: String = _out.path_join("seller_pack_check.pdf")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(pdf)
	file.close()
	var said: Array = []
	if OS.execute("pdfinfo", [path], said, true) != 0 or said.is_empty():
		return -1
	var found: RegExMatch = RegEx.create_from_string("Pages:\\s+(\\d+)").search(str(said[0]))
	DirAccess.remove_absolute(path)
	return int(found.get_string(1)) if found != null else -1


## The Rebrickable list against Rebrickable's own parts and colours tables.
func _rebrickable_list(csv: String, check: String) -> void:
	var known: Dictionary = {}
	for line: String in _gunzipped("res://vendor/rebrickable/parts.csv.gz").split("\n"):
		known[line.get_slice(",", 0)] = true
	var colours: Dictionary = {}
	for line: String in _gunzipped("res://vendor/rebrickable/colors.csv.gz").split("\n"):
		colours[line.get_slice(",", 0)] = true
	var rows: PackedStringArray = csv.strip_edges().split("\n")
	var lots: int = rows.size() - 1
	var pieces: int = 0
	var unknown := PackedStringArray()
	var bad_colour := PackedStringArray()
	for row: String in rows.slice(1):
		var cells: PackedStringArray = row.split(",")
		pieces += int(cells[2])
		if not known.has(cells[0]):
			unknown.append(cells[0])
		if not colours.has(cells[1]):
			bad_colour.append(cells[1])
	var stock: Inventory = Inventory.of(_main.get("_world") as BrickWorld,
		_main.get("_library") as PartLibrary, (_main.get("_store") as ModelStore).scenery)
	print("  the Rebrickable list: %d lots, %d pieces; %d part numbers Rebrickable lacks (%s); %d colours it lacks"
		% [lots, pieces, unknown.size(), ", ".join(unknown), bad_colour.size()])
	_check("its head is Rebrickable's import's (Part,Color,Quantity)", rows[0] == "Part,Color,Quantity")
	_check("it lists every piece of the model (%d of %d)" % [pieces, stock.pieces], pieces == stock.pieces)
	_check("every colour is one of Rebrickable's", bad_colour.is_empty())
	var named: int = 0
	for number: String in unknown:
		if check.contains(" %s " % number):
			named += 1
	_check("each number Rebrickable lacks is named in the check file to match by hand (%d of %d)"
		% [named, unknown.size()], named == unknown.size())
	print("  lots lacking a Rebrickable id: %d of %d" % [unknown.size(), lots])


static func _gunzipped(path: String) -> String:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	return bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()


## The zip's contents shown in the window, at 1280 x 800: each file, its
## size, and the cover.
func _zip_picture(zip_name: String, files: PackedStringArray, sizes: Dictionary, cover: Image,
		said: String) -> void:
	if _out.is_empty():
		return
	for theme: String in ["dark", "light"]:
		ThemeChoice.choose(theme)
		_theme = theme
		var layer := CanvasLayer.new()
		layer.layer = 120
		var panel := PanelContainer.new()
		var ground := StyleBoxFlat.new()
		ground.bg_color = Color8(28, 30, 35) if theme == "dark" else Color8(250, 250, 251)
		ground.border_color = Color8(60, 64, 72) if theme == "dark" else Color8(214, 217, 222)
		ground.set_border_width_all(1)
		ground.set_corner_radius_all(12)
		ground.set_content_margin_all(24)
		panel.add_theme_stylebox_override("panel", ground)
		panel.position = Vector2(160, 90)
		panel.custom_minimum_size = Vector2(960, 620)
		layer.add_child(panel)
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 10)
		panel.add_child(rows)
		var title := Label.new()
		title.text = zip_name
		title.theme_type_variation = &"DialogTitle"
		rows.add_child(title)
		var line := Label.new()
		line.text = said
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.theme_type_variation = &"PanelNote"
		rows.add_child(line)
		var both := HBoxContainer.new()
		both.add_theme_constant_override("separation", 24)
		rows.add_child(both)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.add_child(list)
		for file: String in files:
			var row := Label.new()
			row.text = "%s    %s" % [file, _size_words(int(sizes[file]))]
			list.add_child(row)
		# Under a CanvasLayer the theme's light ink never arrives (only the
		# dark theme is merged into the default): the words inked by hand.
		var ink: Color = Color8(236, 238, 241) if theme == "dark" else Color8(24, 26, 30)
		for words: Label in [title, line] + list.get_children():
			words.add_theme_color_override("font_color", ink if words != line else ink.lerp(ground.bg_color, 0.3))
		var picture := TextureRect.new()
		picture.texture = ImageTexture.create_from_image(cover)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(520, 385)
		both.add_child(picture)
		root.add_child(layer)
		await _shot("zip_contents")
		layer.queue_free()
		await _frames(2)
	ThemeChoice.choose("dark")
	_theme = "dark"


static func _size_words(bytes: int) -> String:
	if bytes >= 1048576:
		return "%.1f MB" % (bytes / 1048576.0)
	return "%d KB" % maxi(1, bytes / 1024)


# -- a style for every booklet -------------------------------------------------------


func _style_for_new() -> void:
	var builder: Builder = _main.get("_builder") as Builder
	await _open("res://models/house.ldr", 20)
	var world: BrickWorld = _main.get("_world") as BrickWorld
	_check("the house's page was never set up: the booklet's own",
		BookletSheet.of(world).paper == "booklet")
	var said: String = _shell.page_setup({"paper": "a5", "portrait": true, "save_as": "Seller A5"})
	print("  %s" % said)
	_check("its page on A5 upright, kept as the style Seller A5", BookletSheet.styles().has("Seller A5"))
	builder.undo()
	await _frames(4)
	var setup: PageSetupDialog = _shell.call("_page_setup") as PageSetupDialog
	if not _check("Page setup is made", setup != null):
		return
	_shell.run("booklet_page_setup")
	for _n: int in 600:
		await process_frame
		if setup.showing():
			break
	await _frames(10)
	var chooser: OptionButton = setup.get("_new_booklets") as OptionButton
	if not _check("Page setup has New booklets", chooser != null and chooser.is_visible_in_tree()):
		return
	var at: int = -1
	for index: int in chooser.item_count:
		if chooser.get_item_text(index) == "Seller A5":
			at = index
	_check("New booklets offers the booklet's own page and the style (%d)" % chooser.item_count,
		chooser.get_item_text(0) == "The booklet's own page" and at > 0)
	var depth: int = builder.history_depth()
	chooser.select(at)
	chooser.item_selected.emit(at)
	await _frames(6)
	_check("chosen, it is kept on this device and changes no model (%s)" % ShellPrefs.value("booklet_style"),
		str(ShellPrefs.value("booklet_style")) == "Seller A5" and builder.history_depth() == depth)
	# New booklets in sight, the pointer off the panel (no tooltip over it).
	var scroll: Node = chooser.get_parent()
	while scroll != null and not (scroll is ScrollContainer):
		scroll = scroll.get_parent()
	if scroll is ScrollContainer:
		(scroll as ScrollContainer).ensure_control_visible(chooser)
	root.warp_mouse(Vector2(root.size) - Vector2(4, 4))
	await create_timer(2.0).timeout
	for theme: String in ["dark", "light"]:
		ThemeChoice.choose(theme)
		_theme = theme
		await _frames(10)
		if scroll is ScrollContainer:
			(scroll as ScrollContainer).ensure_control_visible(chooser)
		await _shot("page_setup_new_booklets")
	ThemeChoice.choose("dark")
	_theme = "dark"
	setup.close()
	await _frames(6)
	# Another model, never set up: on the style.
	await _open("res://models/car.ldr", 20)
	world = _main.get("_world") as BrickWorld
	var sheet: BookletSheet = BookletSheet.of(world)
	_check("a model never set up is laid out on it: %s" % sheet.words(),
		sheet.paper == "a5" and sheet.portrait)
	var maker := BookletMaker.new()
	maker.library = _main.get("_library") as PartLibrary
	_main.add_child(maker)
	var pages: Array[Booklet.Page] = await maker.lay_out_only(world, {}, "car")
	var a5: bool = not pages.is_empty() and maker.document != null \
		and maker.document.sheet.size().is_equal_approx(Vector2(148.0, 210.0))
	maker.queue_free()
	_check("its booklet's %d pages are A5 upright" % pages.size(), a5)
	depth = builder.history_depth()
	said = _shell.page_setup({"margin": 12.0})
	var own: Variant = BookletLooks.booklet(world).get("sheet")
	_check("set up from there it keeps the style and the change, one undo (%s)" % said,
		builder.history_depth() == depth + 1 and own is Dictionary
		and str((own as Dictionary).get("paper", "")) == "a5" and is_equal_approx(float((own as Dictionary).get("margin", 0.0)), 12.0))
	builder.undo()
	await _frames(4)
	BookletSheet.choose_for_new("")
	_check("New booklets back to the booklet's own: a model never set up is on it again",
		BookletSheet.of(world).paper == "booklet")
	BookletSheet.remove_style("Seller A5")


# -- the rest ------------------------------------------------------------------------


func _shot(name: String) -> void:
	if _out.is_empty():
		return
	await _frames(8)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("sellerbook_1280_%s_%s.png" % [_theme, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	_checks += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok
