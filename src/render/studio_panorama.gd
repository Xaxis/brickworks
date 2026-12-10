## An HDR panorama a render is lit by (StudioRender.HDRIS), and what is
## learnt from it to light by: where its brightest light is and how much
## of all its light that is, its average brightness and colour, and a table
## for picking directions in proportion to their light, which is how Best
## casts shadows from all over a photographed place.
##
## Read from a small copy, 64 by 32: enough to find a window or the sun,
## and a few thousand pixels to walk in GDScript once per place.
class_name StudioPanorama
extends RefCounted

var texture: Texture2D
## Towards its brightest light, in its own frame, above the horizon.
var key: Vector3 = Vector3.UP
## The share of all its light within 25 degrees of that.
var key_share: float = 0.0
## Its light summed over the sphere (luminance times solid angle).
var total: float = 1.0
## Its average luminance, for setting its brightness.
var average: float = 1.0
## Its average colour, and its key's, at a luminance of one.
var tint: Color = Color(1, 1, 1)
var key_tint: Color = Color(1, 1, 1)
## The small copy, and the cumulative table over it.
var small: Image
var cdf: PackedFloat32Array = PackedFloat32Array()


## Read a panorama and learn it; null if it will not load.
static func read(path: String) -> StudioPanorama:
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		return null
	var made := StudioPanorama.new()
	made.texture = texture
	var image: Image = texture.get_image()
	if image == null:
		return made
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBF)
	image.resize(64, 32, Image.INTERPOLATE_LANCZOS)
	made.small = image
	made._learn()
	return made


# -- a person's own .hdr (heroshot) ------------------------------------------------

## The most a person's own .hdr may be, in bytes, and in pixels across: a 4K
## panorama is about 25 MB. Bigger is refused before it is read, so a file of
## any size dropped on Render never reaches the decoder.
const OWN_MOST := 32 * 1024 * 1024
const OWN_WIDEST := 4096
## What it is kept at once read: as wide as the places Brickworks ships are
## twice over, so the tracer's float copy of it stays a few tens of MB.
const OWN_KEPT := Vector2i(2048, 1024)


## The size a Radiance .hdr's own header says it is, or why [param bytes]
## are not one this reads: no bigger than OWN_MOST, "#?RADIANCE" or "#?RGBE"
## first, a FORMAT of 32-bit_rle_rgbe if one is named (never XYZE), then the
## blank line and the "-Y H +X W" size line, a panorama twice as wide as it
## is tall and no wider than OWN_WIDEST. Only the header is read.
static func radiance_size(bytes: PackedByteArray) -> Variant:
	if bytes.size() > OWN_MOST:
		return "it is over %d MB" % (OWN_MOST / (1024 * 1024))
	if bytes.size() < 32:
		return "it is not a Radiance .hdr file"
	var head: String = bytes.slice(0, mini(bytes.size(), 4096)).get_string_from_ascii()
	if not (head.begins_with("#?RADIANCE\n") or head.begins_with("#?RGBE\n")):
		return "it is not a Radiance .hdr file"
	var lines: PackedStringArray = head.split("\n")
	var blank: int = lines.find("")
	if blank < 1 or blank + 1 >= lines.size():
		return "its header has no end"
	for n: int in range(1, blank):
		var line: String = lines[n].strip_edges()
		if line.begins_with("FORMAT=") and line != "FORMAT=32-bit_rle_rgbe":
			return "it is %s, and only 32-bit_rle_rgbe is read" % line.substr(7)
	var size: PackedStringArray = lines[blank + 1].strip_edges().split(" ", false)
	if size.size() != 4 or size[0] != "-Y" or size[2] != "+X" or not size[1].is_valid_int() \
			or not size[3].is_valid_int():
		return "its size line is not -Y height +X width"
	var tall: int = size[1].to_int()
	var wide: int = size[3].to_int()
	if wide <= 0 or tall <= 0:
		return "its size line is not -Y height +X width"
	if wide > OWN_WIDEST:
		return "it is %d pixels across, and %d is the most" % [wide, OWN_WIDEST]
	if absf(float(wide) / float(tall) - 2.0) > 0.05:
		return "it is %d by %d, and a panorama is twice as wide as it is tall" % [wide, tall]
	var start: int = 0
	for n: int in blank + 2:
		start += lines[n].length() + 1
	var broken: String = _scanlines_broken(bytes, start, wide, tall)
	if not broken.is_empty():
		return broken
	return Vector2i(wide, tall)


## Why the pictures after the header, from [param start], are not [param
## wide] by [param tall] pixels as Godot's reader reads them, or "". Its
## run-length reader trusts every count: a count of 0, or one the file ends
## before, loops for ever, and one past the scanline's end writes past the
## picture. So each scanline's runs are walked here first, and nothing is
## decoded that would do either (a cut-short file hung the reader, heroshot).
## A file of at most OWN_MOST bytes has at most half that many runs.
static func _scanlines_broken(bytes: PackedByteArray, start: int, wide: int, tall: int) -> String:
	var size: int = bytes.size()
	if wide < 8 or wide >= 32768:
		return "" if start + wide * tall * 4 <= size else "it is cut short"
	var at: int = start
	for _line: int in tall:
		if at + 4 > size:
			return "it is cut short"
		if bytes[at] != 2 or bytes[at + 1] != 2 or bytes[at + 2] & 0x80:
			# A flat scanline, read whole as it stands.
			at += wide * 4
			continue
		if (bytes[at + 2] << 8 | bytes[at + 3]) != wide:
			return "its pictures are damaged"
		at += 4
		for _channel: int in 4:
			var done: int = 0
			while done < wide:
				if at >= size:
					return "it is cut short"
				var count: int = bytes[at]
				if count > 128:
					count -= 128
					at += 2
				else:
					at += 1 + count
				if count == 0 or done + count > wide:
					return "its pictures are damaged"
				done += count
	return "" if at <= size else "it is cut short"


## A person's own .hdr, its [param bytes] as read on this device, checked
## (radiance_size), read and learnt; or why not, in words. Nothing of it is
## sent anywhere or kept with the model: the decoder reads it from a file of
## this app's own on the device, taken away again at once.
static func own(bytes: PackedByteArray) -> Variant:
	var size: Variant = radiance_size(bytes)
	if size is String:
		return size
	var path: String = "user://own_light_%d.hdr" % Time.get_ticks_usec()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "it could not be read here"
	file.store_buffer(bytes)
	file.close()
	var image: Image = Image.load_from_file(path)
	DirAccess.remove_absolute(path)
	if image == null or image.is_empty() or image.get_size() != size:
		return "it could not be read: its pictures are not as its header says"
	return from_image(image)


## A panorama made from [param image], an equirectangular picture in linear
## light: kept at OWN_KEPT at most, learnt as [method read] learns a file.
static func from_image(image: Image) -> StudioPanorama:
	var kept: Image = image.duplicate() as Image
	if kept.is_compressed():
		kept.decompress()
	kept.convert(Image.FORMAT_RGBH)
	if kept.get_width() > OWN_KEPT.x:
		kept.resize(OWN_KEPT.x, OWN_KEPT.y, Image.INTERPOLATE_BILINEAR)
	var made := StudioPanorama.new()
	made.texture = ImageTexture.create_from_image(kept)
	var small: Image = kept.duplicate() as Image
	small.convert(Image.FORMAT_RGBF)
	small.resize(64, 32, Image.INTERPOLATE_LANCZOS)
	made.small = small
	made._learn()
	return made


func _learn() -> void:
	var wide: int = small.get_width()
	var tall: int = small.get_height()
	var sum: float = 0.0
	var weights: float = 0.0
	var brightest: float = -1.0
	cdf = PackedFloat32Array()
	cdf.resize(wide * tall)
	for y: int in tall:
		var down: float = PI * (float(y) + 0.5) / float(tall)
		var solid: float = sin(down) * (TAU / float(wide)) * (PI / float(tall))
		for x: int in wide:
			var level: float = small.get_pixel(x, y).get_luminance()
			sum += level * solid
			weights += solid
			cdf[y * wide + x] = sum
			# Above the horizon only: a key from under the floor lights
			# nothing anybody can see.
			if level > brightest and down < PI * 0.5:
				brightest = level
				key = direction(Vector2((float(x) + 0.5) / float(wide),
					(float(y) + 0.5) / float(tall)))
	total = maxf(sum, 0.0001)
	average = total / maxf(weights, 0.0001)
	for n: int in cdf.size():
		cdf[n] /= total
	var near_key: float = 0.0
	var colours := Color(0, 0, 0)
	var key_colours := Color(0, 0, 0)
	for y: int in tall:
		var down: float = PI * (float(y) + 0.5) / float(tall)
		var solid: float = sin(down) * (TAU / float(wide)) * (PI / float(tall))
		for x: int in wide:
			var way: Vector3 = direction(Vector2((float(x) + 0.5) / float(wide),
				(float(y) + 0.5) / float(tall)))
			var here: Color = small.get_pixel(x, y)
			colours += here * solid
			if way.dot(key) > cos(deg_to_rad(25.0)):
				near_key += here.get_luminance() * solid
				key_colours += here * solid
	key_share = clampf(near_key / total, 0.0, 1.0)
	tint = _level_of(colours)
	key_tint = _level_of(key_colours)


## A colour brought to a luminance of one.
static func _level_of(colour: Color) -> Color:
	var level: float = maxf(colour.get_luminance(), 0.0001)
	return Color(colour.r / level, colour.g / level, colour.b / level).clamp(
		Color(0, 0, 0), Color(2, 2, 2))


## A direction from a point of a panorama, as Godot's sky reads one: across
## is atan2(x, -z) from 0 to 1, down is acos(y) from 0 to 1.
static func direction(at: Vector2) -> Vector3:
	var around: float = at.x * TAU
	var down: float = at.y * PI
	return Vector3(sin(around) * sin(down), cos(down), -cos(around) * sin(down))


## The small copy's pixel a world direction falls on, the panorama turned
## [param turn] about the vertical.
func cell(way: Vector3, turn: float) -> Vector2i:
	var own: Vector3 = Basis(Vector3.UP, -turn) * way
	var around: float = atan2(own.x, -own.z)
	if around < 0.0:
		around += TAU
	var across: int = clampi(int(around / TAU * float(small.get_width())), 0,
		small.get_width() - 1)
	var down: int = clampi(int(acos(clampf(own.y, -1.0, 1.0)) / PI
		* float(small.get_height())), 0, small.get_height() - 1)
	return Vector2i(across, down)


## A direction picked in proportion to the panorama's light, from a point
## of the unit square.
func pick(at: Vector2) -> Vector3:
	var wide: int = small.get_width()
	var tall: int = small.get_height()
	var index: int = mini(cdf.bsearch(at.x), cdf.size() - 1)
	var x: int = index % wide
	var y: int = index / wide
	# Anywhere in the cell, not its middle: fewer, sharper copies of the
	# same shadow otherwise.
	var within := Vector2(at.y, fposmod(at.y * 7.31 + at.x * 3.17, 1.0))
	return direction(Vector2((float(x) + within.x) / float(wide),
		(float(y) + within.y) / float(tall)))
