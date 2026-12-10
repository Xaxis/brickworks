## A booklet's pages saved as pictures, a PNG a page, in one zip: what
## Studio's Instruction Maker saves beside its PDF, for a page to go on a
## web page or into a document of its own.
##
## Each page is what BookletRead reads off the booklet's own page, drawn
## here as the browser draws it, at 300 dots an inch, what a page is
## printed at, and said so in the PNG (its pHYs): the words, lines and
## boxes are as sharp as print, and a step's picture is the booklet's own,
## drawn smooth to that size. The words are set in the type the PDF
## carries (BookletPdf.TYPE), so a page reads alike on every computer and
## on the web, which has no Helvetica of its own. Words or a picture its
## designer turned or faded are drawn turned about the same middle and as
## faint as the browser draws them. Each is written into the
## zip before the next is drawn: one page held at a time. One zip, on the
## desktop and on the web alike, because a browser asked for 590 downloads
## at once gives one.
class_name BookletPng
extends Node

## Dots an inch a page is drawn at.
const DPI := 300.0
## The most pixels a booklet's pages are drawn in on the web, all told,
## where the zip is handed to the browser whole, from memory: 134 pages at
## 300 dots an inch. A longer booklet is drawn as fine as that allows (the
## castle's 324 pages at 193 dots an inch), and a zip of Orthanc's at 300
## is not left to run the tab out of memory.
const WEB_MOST_PIXELS := 1.0e9
## Pixels a millimetre a page is drawn at.
var px_per_mm: float = DPI / 25.4
var pages: int = 0
var _viewport: SubViewport
var _canvas: RID
var _read: BookletRead
var _zip: ZIPPacker
var _name: String = ""
var _fonts: Array[Font] = []
var _part_textures: Dictionary = {}
var _dpi_chunk := PackedByteArray()
var _fixed: bool = false


## Draw at [param density] pixels a millimetre rather than at 300 dots an
## inch (a check, drawing at the browser's own size).
func at_density(density: float) -> void:
	px_per_mm = density
	_fixed = true


## Pixels a millimetre for [param pages] pages of [param page] mm on the
## web: 300 dots an inch, or as fine as WEB_MOST_PIXELS allows.
static func web_density(pages: int, page: Vector2 = Booklet.PAGE) -> float:
	var area: float = page.x * page.y * maxf(1.0, pages)
	return minf(DPI / 25.4, sqrt(WEB_MOST_PIXELS / area))


## Every page of the booklet [param from] (a file's path, or a browser
## tab's document, as BookletRead.read_all) into the zip at [param to],
## each named [param name]-001.png and on. Returns the pages written, -1
## when nothing could be.
func write(from: Variant, to: String, name: String, pace: int = 0) -> int:
	_read = BookletRead.new()
	_zip = ZIPPacker.new()
	if _zip.open(to) != OK:
		return -1
	# A PNG is as small as it will be: squeezed again it takes longer for
	# nothing.
	_zip.compression_level = ZIPPacker.COMPRESSION_NONE
	_name = name
	if from is JavaScriptObject and not _fixed:
		var sections: JavaScriptObject = (from as JavaScriptObject).querySelectorAll("section.page")
		# The page's size, as its stylesheet says it (BookletRead).
		var sizing := BookletRead.new()
		var styles: JavaScriptObject = (from as JavaScriptObject).querySelectorAll("style")
		for index: int in int(styles.length):
			sizing.feed("<style>%s</style>" % str((styles.item(index) as JavaScriptObject).textContent))
		px_per_mm = web_density(int(sections.length), sizing.size)
	_fonts = _type()
	_dpi_chunk = dpi_chunk(px_per_mm)
	var count: int = await _read.read_all(from, _page, pace)
	_zip.close()
	_free()
	return count


## The booklet's type, regular and bold, as BookletPdf prints it (on the
## web fetched first, WebPacks.FONTS); the engine's own face for one that
## could not be read, so a page is drawn rather than stopped.
static func _type() -> Array[Font]:
	var out: Array[Font] = []
	for type: Array in BookletPdf.TYPE:
		var face: Font = load(WebPacks.font(str(type[0]))) as Font
		out.append(face if face != null else ThemeDB.fallback_font)
	return out


func _free() -> void:
	if _canvas.is_valid():
		RenderingServer.free_rid(_canvas)
		_canvas = RID()
	if is_instance_valid(_viewport):
		_viewport.queue_free()
	_viewport = null
	_part_textures.clear()


## A PNG's pHYs chunk saying it is [param density] pixels a millimetre,
## for a program that prints or places it to size it by.
static func dpi_chunk(density: float) -> PackedByteArray:
	var body := PackedByteArray("pHYs".to_ascii_buffer())
	var per_metre: int = roundi(density * 1000.0)
	for at: int in 2:
		for shift: int in [24, 16, 8, 0]:
			body.append((per_metre >> shift) & 0xFF)
	body.append(1)
	var out := PackedByteArray([0, 0, 0, 9])
	out.append_array(body)
	var crc: int = _crc32(body)
	for shift: int in [24, 16, 8, 0]:
		out.append((crc >> shift) & 0xFF)
	return out


## PNG's CRC (ISO 3309) of [param bytes], bit by bit: a chunk of a few
## bytes, once a save.
static func _crc32(bytes: PackedByteArray) -> int:
	var crc: int = 0xFFFFFFFF
	for byte: int in bytes:
		crc ^= byte
		for bit: int in 8:
			crc = (crc >> 1) ^ (0xEDB88320 if crc & 1 else 0)
	return crc ^ 0xFFFFFFFF


## [param png] with [param chunk] after its header (IHDR, the first 33
## bytes with the signature), where pHYs goes.
static func _with_chunk(png: PackedByteArray, chunk: PackedByteArray) -> PackedByteArray:
	var out: PackedByteArray = png.slice(0, 33)
	out.append_array(chunk)
	out.append_array(png.slice(33))
	return out


func _page(page: BookletRead.Page) -> void:
	var image: Image = _drawn(page)
	if image == null:
		return
	_zip.start_file("%s-%03d.png" % [_name, page.number])
	_zip.write_file(_with_chunk(image.save_png_to_buffer(), _dpi_chunk))
	_zip.close_file()
	pages += 1


## Page [param number] of the booklet [param html] drawn alone at
## [param density] pixels a millimetre, as every page of the zip is: the
## page as Instructions shows it and its PDF prints it, for a session to
## see (booklet_page, SeeTools). Only that page is read. Null when the
## booklet has no such page.
func page_image(html: String, number: int, density: float) -> Image:
	at_density(density)
	_read = BookletRead.new()
	_fonts = _type()
	# Its title and the parts' pictures are outside the pages: read those,
	# then the one page.
	var wanted: String = "id=\"page-%d\"" % number
	var at: int = 0
	var section: String = ""
	while true:
		var start: int = html.find("<section", at)
		_read.feed(html.substr(at) if start < 0 else html.substr(at, start - at))
		if start < 0:
			break
		var end: int = html.find("</section>", start)
		if end < 0:
			break
		end += "</section>".length()
		var opening: String = html.substr(start, html.find(">", start) - start)
		if opening.contains(wanted):
			section = html.substr(start, end - start)
		at = end
	var image: Image = null
	if not section.is_empty():
		for page: BookletRead.Page in _read.feed(section):
			image = _drawn(page)
	_free()
	return image


## [param page], read as the zip's pages are (BookletRead), drawn alone at
## [param density] pixels a millimetre: the seller's pack's cover
## (Main._save_seller_pack). Null when it could not be. [method done] after.
func one_page(page: BookletRead.Page, density: float) -> Image:
	at_density(density)
	if _fonts.is_empty():
		_fonts = _type()
	return _drawn(page)


## What drawing pages here holds, let go.
func done() -> void:
	_free()


## [param png] saying it is [param density] pixels a millimetre (pHYs), as
## every page of the zip says it.
static func with_dpi(png: PackedByteArray, density: float) -> PackedByteArray:
	return _with_chunk(png, dpi_chunk(density))


## One page, drawn: a picture of it at [member px_per_mm], or null.
func _drawn(page: BookletRead.Page) -> Image:
	if _viewport == null:
		_viewport = SubViewport.new()
		_viewport.size = Vector2i((page.size * px_per_mm).round())
		_viewport.transparent_bg = false
		_viewport.disable_3d = true
		_viewport.msaa_2d = Viewport.MSAA_4X
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_viewport)
		_canvas = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(_canvas, _viewport.find_world_2d().canvas)
	# A page of its own size: the page as its designer set it up.
	if _viewport.size != Vector2i((page.size * px_per_mm).round()):
		_viewport.size = Vector2i((page.size * px_per_mm).round())
	RenderingServer.canvas_item_clear(_canvas)
	var kept: Array = []
	for op: Dictionary in page.ops:
		var turned: bool = op.has("turn") and op.has("pivot")
		if turned:
			# Turned about its pivot: what the browser's rotate() does.
			var pivot: Vector2 = _px(op["pivot"])
			RenderingServer.canvas_item_add_set_transform(_canvas,
				Transform2D(deg_to_rad(float(op["turn"])), pivot) * Transform2D(0.0, -pivot))
		match op["k"]:
			"rect":
				_rect(op)
			"text":
				_text(op)
			"path":
				_path(op)
			"image":
				var texture: Texture2D = _texture(op)
				if texture != null:
					kept.append(texture)
					RenderingServer.canvas_item_add_texture_rect(_canvas, _placed(op, texture),
						texture.get_rid(), false, Color(1, 1, 1, float(op.get("alpha", 1.0))))
		if turned:
			RenderingServer.canvas_item_add_set_transform(_canvas, Transform2D.IDENTITY)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Drawn now, not at the next frame: asked from a browser tab in front,
	# the app's own is out of view and is given none.
	RenderingServer.force_draw(false)
	var image: Image = _viewport.get_texture().get_image()
	kept.clear()
	if image == null or image.is_empty():
		return null
	image.convert(Image.FORMAT_RGB8)
	return image


func _px(mm: Vector2) -> Vector2:
	return mm * px_per_mm


func _rect(op: Dictionary) -> void:
	var at: Rect2 = op["at"]
	var box := StyleBoxFlat.new()
	box.bg_color = op["fill"]
	box.anti_aliasing = true
	box.set_corner_radius_all(roundi(float(op["radius"]) * px_per_mm))
	var line: Color = op["line"]
	if line.a > 0.0 and float(op["width"]) > 0.0:
		box.border_color = line
		box.set_border_width_all(maxi(1, roundi(float(op["width"]) * px_per_mm)))
	box.draw(_canvas, Rect2(_px(at.position), _px(at.size)))


func _text(op: Dictionary) -> void:
	var font: Font = _fonts[1 if op["bold"] else 0]
	var size: int = maxi(1, roundi(float(op["size"]) * px_per_mm))
	var at: Vector2 = _px(op["at"])
	var text: String = op["text"]
	var spacing: float = float(op["spacing"]) * px_per_mm
	var colour: Color = op["colour"]
	colour.a *= float(op.get("alpha", 1.0))
	# Left to right, as the booklet's page sets every line (it says no
	# direction): a run of Hebrew or Arabic in it turned about by the bidi
	# algorithm, as the browser turns it, and as the PDF (BookletPdf).
	if absf(spacing) < 0.3:
		font.draw_string(_canvas, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour,
			TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_WORD_BOUND, TextServer.DIRECTION_LTR)
		return
	# Set closer (a step number, a title), the line shaped whole where its
	# letters are not one glyph each left to right (Hebrew, Arabic's joined
	# letters, an emoji of several), its glyphs drawn where the shaping puts
	# them, the spacing after each cluster: a letter at a time, a Hebrew or
	# Arabic title was drawn backwards and its letters apart (pdfbidi).
	var glyphs: Array = BookletPdf.shaped(text, font.get_rids(), size)
	if not BookletPdf.plain(glyphs):
		var server: TextServer = TextServerManager.get_primary_interface()
		for index: int in glyphs.size():
			var glyph: Dictionary = glyphs[index]
			var by: RID = glyph["font_rid"]
			var where: Vector2 = at + (glyph["offset"] as Vector2)
			if by.is_valid():
				server.font_draw_glyph(by, _canvas, size, where, int(glyph["index"]), colour)
			elif int(glyph["index"]) > 0:
				server.draw_hex_code_box(_canvas, size, where, int(glyph["index"]), colour)
			at.x += float(glyph["advance"])
			if index + 1 == glyphs.size() or int(glyphs[index + 1]["start"]) != int(glyph["start"]):
				at.x += spacing
		return
	# Letter by letter otherwise. A letter the type has none of (CJK, an
	# emoji) is drawn as the rest of the page's words are, in the type the
	# system has for it: draw_char draws nothing for it, and up to 2026-11-07
	# a CJK title left the cover's band empty.
	for index: int in text.length():
		var letter: String = text[index]
		if font.has_char(letter.unicode_at(0)):
			font.draw_char(_canvas, at, letter.unicode_at(0), size, colour)
		else:
			font.draw_string(_canvas, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
		at.x += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + spacing


func _path(op: Dictionary) -> void:
	var fill: Color = op["fill"]
	var line: Color = op["line"]
	var width: float = maxf(1.0, float(op["width"]) * px_per_mm)
	var shapes: Array = []
	for points: PackedVector2Array in op["lines"]:
		var scaled := PackedVector2Array()
		for point: Vector2 in points:
			scaled.append(point * px_per_mm)
		shapes.append(scaled)
	var stroke := func() -> void:
		if line.a <= 0.0:
			return
		for scaled: PackedVector2Array in shapes:
			var drawn: PackedVector2Array = scaled
			if op["closed"] and scaled.size() > 2:
				drawn = scaled.duplicate()
				drawn.append(scaled[0])
			RenderingServer.canvas_item_add_polyline(_canvas, drawn, PackedColorArray([line]),
				width, true)
	var filled := func() -> void:
		if fill.a <= 0.0 or not op["closed"]:
			return
		for scaled: PackedVector2Array in shapes:
			if scaled.size() >= 3:
				RenderingServer.canvas_item_add_polygon(_canvas, scaled, PackedColorArray([fill]))
	if op["stroke_first"]:
		stroke.call()
		filled.call()
	else:
		filled.call()
		stroke.call()


func _texture(op: Dictionary) -> Texture2D:
	var part: String = op["part"]
	if not part.is_empty():
		if not _part_textures.has(part):
			_part_textures[part] = _decoded(str(_read.parts.get(part, "")))
		return _part_textures[part]
	return _decoded(str(op["src"]))


static func _decoded(uri: String) -> Texture2D:
	var comma: int = uri.find(",")
	if not uri.begins_with("data:") or comma < 0:
		return null
	var bytes: PackedByteArray = Marshalls.base64_to_raw(uri.substr(comma + 1))
	var image := Image.new()
	var error: int = ERR_FILE_UNRECOGNIZED
	if uri.begins_with("data:image/jpeg"):
		error = image.load_jpg_from_buffer(bytes)
	elif uri.begins_with("data:image/webp"):
		error = image.load_webp_from_buffer(bytes)
	elif uri.begins_with("data:image/png"):
		error = image.load_png_from_buffer(bytes)
	if error != OK or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)


## Where a picture goes in pixels: its box, or, for a part's, fitted
## inside it and stood on its foot; the picture behind the page covering
## it, the page cutting it.
func _placed(op: Dictionary, texture: Texture2D) -> Rect2:
	var at: Rect2 = op["at"]
	var natural := Vector2(texture.get_width(), texture.get_height())
	if bool(op.get("cover", false)):
		var covering: Vector2 = natural * maxf(at.size.x / maxf(natural.x, 1.0),
			at.size.y / maxf(natural.y, 1.0))
		return Rect2(_px(at.get_center() - covering * 0.5), _px(covering))
	if str(op["part"]).is_empty():
		return Rect2(_px(at.position), _px(at.size))
	var scale: float = minf(at.size.x / maxf(natural.x, 1.0), at.size.y / maxf(natural.y, 1.0))
	var fitted: Vector2 = natural * scale
	return Rect2(_px(Vector2(at.position.x + (at.size.x - fitted.x) * 0.5, at.end.y - fitted.y)),
		_px(fitted))
